"""Update the numbers and figures of the final presentation from the analysis results.

Usage (from any folder):
    python presentation/update_presentation.py                   # update presentation_group_07.pptx
    python presentation/update_presentation.py --check           # change nothing, error if something differs
    python presentation/update_presentation.py --input deck.pptx # another copy of the deck
    python presentation/update_presentation.py --analysis folder # other results (for tests)

How it works
- slide_bindings.json holds the sentences with numbers, for example "{02/garages_usable|int} garages".
  The script looks for the sentence in the deck and replaces only the digits. Layout and words stay.
- If the group has rewritten a sentence, the words directly around the number are enough.
  If they are gone too, the script prints a warning and leaves the text alone.
- Figures are replaced inside the same box, without distortion.
- Statements such as "not supported" are never rewritten. The script prints a warning
  if the results no longer fit the statement.
"""
import argparse
import base64
import hashlib
import io
import json
import re
import shutil
import sys
from datetime import date, datetime
from html.parser import HTMLParser
from pathlib import Path

try:
    from PIL import Image, ImageChops, ImageDraw, ImageFont
    from pptx import Presentation
    from pptx.oxml.ns import qn
    from pptx.util import Pt
except ImportError as error:
    sys.exit(f"{error}. Install the two packages first: pip install python-pptx pillow")

FOLDER = Path(__file__).resolve().parent
REPO = FOLDER.parent
DECK = FOLDER / "presentation_group_07.pptx"
BINDINGS = FOLDER / "slide_bindings.json"
MINUS = "\u2212"


# ---------------------------------------------------------------- values

def load_results(folder):
    """Read results_summary.json and add a few derived values."""
    r = json.loads((folder / "results_summary.json").read_text(encoding="utf-8"))
    r["effects"] = {row["label"]: row for row in r["07"]["h2"]["effects"]
                    if row["outcome"] == "Mean occupancy"}
    r["effects"]["Difference"] = next(row for name, row in r["effects"].items() if name.startswith("Centre "))
    steps = r["02"]["rows_after_step"]
    names = ["raw", "operational_status", "source_age", "positive_capacity", "non_negative_free_spaces",
             "effective_capacity", "garage_quality"]
    rainy = r["07"]["h2"]["rainy_days_by_city"].values()
    cities = r["04"]["mean_occupancy_by_city_pct"].values()
    forest, baseline = (r["08"]["last_days"]["threshold_95"][name] for name in ("forest", "baseline"))
    rmse = r["07"]["h1"]["holdout"]["last_days"]["models"]
    r["derived"] = {
        "lost": {after: steps[before] - steps[after] for before, after in zip(names, names[1:])},
        "rainy_min": min(rainy), "rainy_max": max(rainy),
        "city_min": min(cities), "city_max": max(cities),
        "rows_lost_in_joins": r["02"]["garage_hours"] - r["03"]["garage_hours"],
        "forest_minus_baseline_recall": forest["recall"] - baseline["recall"],
        "forest_minus_baseline_precision": forest["precision"] - baseline["precision"],
        "rmse_gain_of_weather": rmse["ols_t"]["rmse_pp"] - rmse["ols_tw"]["rmse_pp"],
    }
    return r


def lookup(results, path):
    """Find a value by its path, for example 07/h1/r2_model_t."""
    value = results
    for part in path.split("/"):
        value = value[part]
    return value


def number(value, digits):
    return f"{value:,.{digits}f}".replace("-", MINUS)


def signed(value, digits):
    text = f"{abs(value):,.{digits}f}"
    if float(text.replace(",", "")) == 0:
        return text
    return (MINUS if value < 0 else "+") + text


def p_value(value):
    return "p < 0.001" if value < 0.001 else f"p = {value:.3f}"


def day(value, pattern):
    d = date.fromisoformat(value)
    return f"{d.day} {d.strftime(pattern)}"


NUMBER = r"[+\-\u2212\u2013]?\d+(?:[,\u2019']\d{3})*(?:\.\d+)?"
FORMATS = {  # name: (value to text, pattern that finds an old value)
    "int": (lambda v: number(v, 0), NUMBER),
    "thousand": (lambda v: number(round(v, -3), 0), NUMBER),
    "f1": (lambda v: number(v, 1), NUMBER),
    "f2": (lambda v: number(v, 2), NUMBER),
    "f3": (lambda v: number(v, 3), NUMBER),
    "f4": (lambda v: number(v, 4), NUMBER),
    "s1": (lambda v: signed(v, 1), NUMBER),
    "abs1": (lambda v: number(abs(v), 1), NUMBER),
    "x100_0": (lambda v: number(100 * v, 0), NUMBER),
    "x100_1": (lambda v: number(100 * v, 1), NUMBER),
    "p": (p_value, r"p\s*[<=>]\s*\d*\.\d+"),
    "hour": (lambda v: f"{v:02d}:00", r"\d{1,2}:00"),
    "day": (lambda v: day(v, "%b"), r"\d{1,2} [A-Z][a-z]{2}(?![a-z])"),
    "day_year": (lambda v: day(v, "%b %Y"), r"\d{1,2} [A-Z][a-z]{2} \d{4}"),
    "day_long": (lambda v: day(v, "%B"), r"\d{1,2} [A-Z][a-z]{2,}"),
}
TOKEN = re.compile(r"\{([^{}|]+)\|(\w+)\}")


def split_template(template):
    """Return the parts of a template: plain text (str) or placeholder (path, format)."""
    parts, position = [], 0
    for match in TOKEN.finditer(template):
        if match.start() > position:
            parts.append(template[position:match.start()])
        parts.append((match[1], match[2]))
        position = match.end()
    if position < len(template):
        parts.append(template[position:])
    return parts


def render(template, results):
    return "".join(part if isinstance(part, str) else FORMATS[part[1]][0](lookup(results, part[0]))
                   for part in split_template(template))


# ---------------------------------------------------------------- text in the deck

def literal(text):
    """Pattern for plain text that accepts other blanks, dashes and quotes."""
    out = ""
    for piece in re.split(r"(\s+)", text):
        if piece.isspace():
            out += r"\s+"
        else:
            piece = re.escape(piece).replace(r"\-", "-")
            out += re.sub(r"[-\u2212\u2013]", "[-\u2212\u2013]", re.sub(r"['\u2019]", "['\u2019]", piece))
    return out


def pattern(parts, target=None):
    """Regular expression for template parts. The target (or every placeholder) is a group."""
    out = ""
    for i, part in enumerate(parts):
        if isinstance(part, str):
            out += literal(part)
        else:
            out += f"({FORMATS[part[1]][1]})" if target in (None, i) else f"(?:{FORMATS[part[1]][1]})"
    return re.compile(out)


def neighbourhood(parts, i, before, after, size=22):
    """The placeholder i with up to `size` characters of plain text on the wanted sides."""
    left, right = [], []
    for wanted, store, indexes in ((before, left, range(i - 1, -1, -1)), (after, right, range(i + 1, len(parts)))):
        room = size if wanted else 0
        for j in indexes:
            if room <= 0:
                break
            part = parts[j]
            if isinstance(part, str):
                part = part[-room:] if store is left else part[:room]
                room -= len(part)
            store.append(part)
    left.reverse()
    plain = sum(len(p) for p in left + right if isinstance(p, str))
    return left + [parts[i]] + right, len(left), plain


class Paragraph:
    """Text of a paragraph, joined over its runs, with a safe replacement of a part."""

    def __init__(self, element):
        self.nodes = []
        self.text = ""
        for child in element:
            if child.tag in (qn("a:r"), qn("a:fld")):
                node = child.find(qn("a:t"))
                if node is not None:
                    self.nodes.append((len(self.text), node))
                    self.text += node.text or ""
            elif child.tag == qn("a:br"):
                self.text += "\n"

    def replace(self, start, end, new):
        first = True
        for offset, node in self.nodes:
            old = node.text or ""
            a, b = max(start - offset, 0), min(end - offset, len(old))
            if a >= b:
                continue
            node.text = old[:a] + (new if first else "") + old[b:]
            first = False


def paragraphs(slide, shape_name, cell=None):
    """All paragraphs of a shape (or table, or the notes). None if the shape does not exist.

    cell = [text of the first column, column header] limits a table to one cell.
    """
    if shape_name == "notes":
        if not slide.has_notes_slide or slide.notes_slide.notes_text_frame is None:
            return None
        return list(slide.notes_slide.notes_text_frame._txBody.iter(qn("a:p")))
    found = [shape for shape in walk(slide.shapes) if shape.name == shape_name]
    if cell and found and found[0].has_table:
        rows = [list(row.cells) for row in found[0].table.rows]
        columns = [i for i, c in enumerate(rows[0]) if clean(c.text) == clean(cell[1])]
        return [p for row in rows[1:] if clean(row[0].text) == clean(cell[0])
                for i in columns for p in row[i]._tc.iter(qn("a:p"))]
    return [p for shape in found for p in shape._element.iter(qn("a:p"))] if found else None


def clean(text):
    return re.sub(r"\s+", " ", text).strip().lower()


def walk(shapes):
    for shape in shapes:
        yield shape
        if shape.shape_type == 6:
            yield from walk(shape.shapes)


def find_once(regex, elements):
    """The only match of a pattern, or None if there is no match or more than one."""
    hits = [(element, match) for element in elements for match in regex.finditer(Paragraph(element).text)]
    return hits[0] if len(hits) == 1 else None


def update_text(binding, slide, results, report, place):
    parts = split_template(binding["text"])
    elements = paragraphs(slide, binding["shape"], binding.get("cell"))
    if elements is None:  # renamed shape: search the whole slide
        elements = list(slide._element.iter(qn("a:p")))
    whole = find_once(pattern(parts), elements)
    todo = []
    group = 0
    for i, part in enumerate(parts):
        if isinstance(part, str):
            continue
        group += 1
        try:
            new = FORMATS[part[1]][0](lookup(results, part[0]))
        except (KeyError, TypeError):
            report["missing"].append(f"{place}: no value {part[0]} in the results")
            continue
        hit = None
        if whole:
            element, match = whole
            hit = (element, *match.span(group), match[group])
        else:
            for before, after in ((True, True), (True, False), (False, True)):
                near, target, plain = neighbourhood(parts, i, before, after)
                if plain < 6:
                    continue
                found = find_once(pattern(near, target), elements)
                if found:
                    hit = (found[0], *found[1].span(1), found[1][1])
                    break
        if hit is None:
            report["not_found"].append(f"{place}: «{new}» ({part[0]}) in: {binding['text'][:90]}")
            continue
        todo.append((*hit, new, part[0]))
    # from the end to the start, so that the positions stay correct
    for element, start, end, old, new, path in sorted(todo, key=lambda item: -item[1]):
        if re.sub(r"[\s\u00a0]+", " ", old).replace("\u2013", MINUS).replace("-", MINUS) == new:
            continue
        Paragraph(element).replace(start, end, new)
        report["changed"].append(f"{place}: {old} -> {new}   ({path})")


# ---------------------------------------------------------------- figures

class TableText(HTMLParser):
    """Rows of the first HTML table of a notebook output."""

    def __init__(self, html):
        super().__init__()
        self.rows, self.cell = [], None
        self.feed(html)

    def handle_starttag(self, tag, attrs):
        if tag == "tr":
            self.rows.append([])
        elif tag in ("td", "th"):
            self.cell = ""

    def handle_data(self, data):
        if self.cell is not None:
            self.cell += data

    def handle_endtag(self, tag):
        if tag in ("td", "th") and self.cell is not None:
            self.rows[-1].append(self.cell.strip())
            self.cell = None


def notebook_cell(folder, spec):
    """Find a cell by a piece of its code, so that inserted cells do no harm."""
    notebook = json.loads((REPO / spec["notebook"] if "/" in spec["notebook"] else folder / spec["notebook"])
                          .read_text(encoding="utf-8"))
    for cell in notebook["cells"]:
        if cell["cell_type"] == "code" and spec["find"] in "".join(cell["source"]):
            return cell
    raise LookupError(f"no cell with «{spec['find']}» in {spec['notebook']}")


def output_lines(cell, part):
    """Text of one output of a cell. HTML tables can be cut to some columns and rows."""
    outputs = [o for o in cell["outputs"] if "text" in o or "data" in o]
    output = outputs[part["output"]]
    if "text" in output:
        lines = "".join(output["text"]).rstrip().split("\n")
        return lines[slice(*part.get("lines", [None, None]))]
    if "text/html" in output["data"]:
        rows = [row for row in TableText("".join(output["data"]["text/html"])).rows if row]
        width = max(map(len, rows))
        rows = [[""] * (width - len(row)) + row for row in rows]
        rows = [rows[0]] + rows[1:][slice(*part.get("rows", [None, None]))]
        rows = [[row[i] for i in part.get("columns", range(width))] for row in rows]
        widths = [max(len(row[i]) for row in rows) for i in range(len(rows[0]))]
        is_number = [all(re.match(r"^(NaN|<NA>|[-+\u2212]?[\d.,e-]+|<?1?e-\d+|)$", row[i]) for row in rows[1:])
                     for i in range(len(rows[0]))]
        return ["  ".join(c.rjust(w) if n else c.ljust(w) for c, w, n in zip(row, widths, is_number)).rstrip()
                for row in rows]
    return "".join(output["data"]["text/plain"]).split("\n")


def draw_cell(folder, spec):
    """Draw code and output of notebook cells as they look in Jupyter (monospace, 200 dpi)."""
    from matplotlib import get_data_path
    mono = Path(get_data_path()) / "fonts" / "ttf" / "DejaVuSansMono.ttf"
    scale = 200 / 72
    width, height = (round(x * scale) for x in spec["box"][2:])
    blocks = []
    for part in spec["parts"]:
        cell = notebook_cell(folder, part)
        if part["kind"] == "code":
            source = "".join(cell["source"]).split("\n")
            if "from" in part:
                start = next(i for i, line in enumerate(source) if part["from"] in line)
                source = source[start:start + part["count"]]
                indent = min(len(line) - len(line.lstrip()) for line in source if line.strip())
                source = [line[indent:] for line in source]
            count = cell.get("execution_count")
            blocks.append((f"In [{count}]:" if count else "In [ ]:", source, True))
        else:
            blocks.append((part.get("label", "Out:"), output_lines(cell, part), False))
    pad = 7
    longest = max(len(line) for _, lines, _ in blocks for line in lines)
    total = sum(len(lines) + 1 for _, lines, _ in blocks)
    size = max((spec["box"][2] - 2 * pad) / longest / 0.602, 9)  # stay readable, long lines end with «…»
    size = min(size, spec.get("max_pt", 11),
               (spec["box"][3] - 2 * pad - 6 * (len(blocks) - 1)) / total / 1.28)  # never cut the last line
    room = int((spec["box"][2] - 2 * pad) / (size * 0.602))
    blocks = [(label, [line if len(line) <= room else line[:room - 1] + "…" for line in lines], is_code)
              for label, lines, is_code in blocks]
    font = ImageFont.truetype(str(mono), round(size * scale))
    small = ImageFont.truetype(str(mono), round(9 * scale))
    image = Image.new("RGB", (width, height), "#FFFFFF")
    pen = ImageDraw.Draw(image)
    y, step = pad * scale, size * 1.28 * scale
    for label, lines, is_code in blocks:
        block = (len(lines) + 1) * step
        if is_code:
            pen.rectangle([0, y - 4 * scale, width, y + block + 1 * scale], fill="#F1F4F8")
        pen.text((pad * scale, y), label, font=small, fill="#1F5FA8" if is_code else "#A8521A")
        y += step
        for line in lines:
            pen.text((pad * scale, y), line, font=font,
                     fill="#6B7585" if line.strip().startswith("#") else "#14213D")
            y += step
        y += 6 * scale
    buffer = io.BytesIO()
    image.save(buffer, "PNG", dpi=(200, 200))
    return buffer.getvalue()


def figure_bytes(folder, spec):
    if spec["source"] == "png":
        return (folder / spec["file"]).read_bytes()
    if spec["source"] == "output":  # a plot that is stored in an executed notebook
        cell = notebook_cell(folder, spec)
        plots = [o["data"]["image/png"] for o in cell["outputs"] if "image/png" in o.get("data", {})]
        return base64.b64decode("".join(plots[spec.get("output", 0)]))
    return draw_cell(folder, spec)


def same_picture(old, new):
    """Identical files, or the same picture after PowerPoint has compressed it."""
    if hashlib.sha1(old).digest() == hashlib.sha1(new).digest():
        return True
    a, b = (Image.open(io.BytesIO(x)).convert("RGB") for x in (old, new))
    if a.size == b.size:
        return ImageChops.difference(a, b).getbbox() is None
    if abs(a.width / a.height - b.width / b.height) > 0.01:
        return False
    size = (min(a.width, b.width, 900), min(a.height, b.height, round(900 * a.height / a.width)))
    difference = ImageChops.difference(a.resize(size), b.resize(size)).convert("L")
    return difference.getextrema()[1] < 60


def fit(box, data):
    """Largest centred frame inside the box with the proportions of the picture (in points)."""
    width, height = Image.open(io.BytesIO(data)).size
    left, top, w, h = box
    factor = min(w / width, h / height)
    return left + (w - width * factor) / 2, top + (h - height * factor) / 2, width * factor, height * factor


def update_figure(spec, slide, folder, report, place):
    picture = next((s for s in walk(slide.shapes) if s.name == spec["shape"]), None)
    if picture is None or picture._element.find(qn("p:blipFill")) is None:
        report["not_found"].append(f"{place}: picture «{spec['shape']}»")
        return
    try:
        new = figure_bytes(folder, spec)
    except (LookupError, OSError) as error:
        report["missing"].append(f"{place}: {error}")
        return
    blip = picture._element.find(qn("p:blipFill")).find(qn("a:blip"))
    old = slide.part.related_part(blip.get(qn("r:embed"))).blob
    if same_picture(old, new):
        return
    frame = [picture.left.pt, picture.top.pt, picture.width.pt, picture.height.pt]
    planned = fit(spec["box"], old)
    moved = any(abs(a - b) > 1.5 for a, b in zip(frame, planned))
    box = frame if moved else spec["box"]  # a picture moved by hand keeps its new place
    _, relation = slide.part.get_or_add_image_part(io.BytesIO(new))
    blip.set(qn("r:embed"), relation)
    picture.left, picture.top, picture.width, picture.height = (Pt(x) for x in fit(box, new))
    report["changed"].append(f"{place}: new picture «{spec['shape']}»")


# ---------------------------------------------------------------- label and statements

def update_label(label, slide, results, report, place):
    """The label «Provisional results» is hidden when the results are final."""
    shape = next((s for s in walk(slide.shapes) if s.name == label["shape"]), None)
    if shape is None:
        if results["meta"]["provisional"]:
            report["not_found"].append(f"{place}: label «{label['shape']}»")
        return
    properties = next(shape._element.iter(qn("p:cNvPr")))
    hidden, wanted = properties.get("hidden") in ("1", "true"), not results["meta"]["provisional"]
    if hidden != wanted:
        properties.set("hidden", "1") if wanted else properties.attrib.pop("hidden")
        report["changed"].append(f"{place}: label «Provisional results» " + ("hidden" if wanted else "shown"))
    update_text({"shape": label["shape"], "text": label["text"]}, slide, results, report, place)


def holds(condition, results):
    path, operator, limit = condition
    try:
        value = lookup(results, path)
    except (KeyError, TypeError):
        return False, "no value"
    if value is None:
        return False, value
    return {"==": value == limit, "!=": value != limit, "<": value < limit, "<=": value <= limit,
            ">": value > limit, ">=": value >= limit}[operator], value


def check_statements(statements, results, numbers):
    """Statements whose condition is no longer true, with the slides concerned."""
    warnings = []
    for item in statements:
        failed = [(c, value) for c in item["if"] for ok, value in [holds(c, results)] if not ok]
        if failed:
            reasons = "; ".join(f"{c[0]} is {value!r}, written for {c[1]} {c[2]!r}" for c, value in failed)
            where = ", ".join(str(numbers.get(key, f"? ({key})")) for key in item["slides"])
            warnings.append(f"slide {where}: «{item['says']}»\n      {reasons}")
    return warnings


# ---------------------------------------------------------------- main

def find_slides(deck, bindings):
    """Slides by their permanent id, so that they can be reordered in PowerPoint."""
    by_id = {slide.slide_id: (n, slide) for n, slide in enumerate(deck.slides, 1)}
    by_name = {slide._element.cSld.get("name"): (n, slide) for n, slide in enumerate(deck.slides, 1)}
    found = {}
    for key, slide_id in bindings["slides"].items():
        hit = by_name.get(f"slide:{key}") or by_id.get(slide_id)
        if hit:
            found[key] = hit
    return found


def run(deck, bindings, results, folder):
    report = {"changed": [], "not_found": [], "missing": []}
    slides = find_slides(deck, bindings)
    for key in bindings["slides"]:
        if key not in slides:
            report["not_found"].append(f"slide «{key}» (deleted or copied to another file)")
    for kind, handler in (("texts", None), ("figures", None)):
        for item in bindings[kind]:
            if item["slide"] not in slides:
                continue
            n, slide = slides[item["slide"]]
            place = f"slide {n}" + (" notes" if item["shape"] == "notes" else "")
            if kind == "texts":
                update_text(item, slide, results, report, place)
            else:
                update_figure(item, slide, folder, report, place)
    for key in bindings["label"]["slides"]:
        if key in slides:
            update_label(bindings["label"], slides[key][1], results, report, f"slide {slides[key][0]}")
    report["statements"] = check_statements(bindings["statements"], results,
                                            {key: n for key, (n, _) in slides.items()})
    return report


def main():
    parser = argparse.ArgumentParser(description="Update numbers and figures of the final presentation.")
    parser.add_argument("--input", type=Path, default=DECK, help="deck to update in place")
    parser.add_argument("--check", action="store_true", help="change nothing, return an error if something differs")
    parser.add_argument("--analysis", type=Path, default=REPO / "analysis",
                        help="folder with results_summary.json, the figures and the notebooks")
    options = parser.parse_args()
    if not options.input.exists():
        sys.exit(f"Deck not found: {options.input}")
    if not options.check and options.input.with_name("~$" + options.input.name).exists():
        sys.exit("The deck is open in PowerPoint. Close it first.")

    bindings = json.loads(BINDINGS.read_text(encoding="utf-8"))
    results = load_results(options.analysis)
    deck = Presentation(str(options.input))
    report = run(deck, bindings, results, options.analysis)

    titles = {"changed": "Differences" if options.check else "Changed",
              "not_found": "WARNING, not found in the deck (update by hand)",
              "missing": "WARNING, no value in the results",
              "statements": "WARNING, statement no longer fits the results (rewrite by hand)"}
    for name, title in titles.items():
        print(f"{title}: {len(report[name])}")
        for line in report[name]:
            print("   ", line)

    if options.check:
        # Only wrong numbers, old pictures and missing results are errors. The warnings need a person.
        if report["changed"] or report["missing"]:
            print("The deck does NOT match the results.")
            sys.exit(1)
        warnings = len(report["not_found"]) + len(report["statements"])
        print("All numbers match." if not warnings else
              f"All numbers that were found match. {warnings} warnings: check these sentences by hand.")
        return
    if not report["changed"]:
        print("Nothing to change, the deck was not saved.")
        return
    backup = options.input.with_name(f"{options.input.stem}_backup_{datetime.now():%Y%m%d_%H%M%S}.pptx")
    shutil.copy2(options.input, backup)
    deck.save(str(options.input))
    print(f"Saved {options.input.name}. Backup of the old version: {backup.name}")
    print("Now read the warnings, look at the slides and export the PDF again.")


if __name__ == "__main__":
    main()
