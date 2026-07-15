from pathlib import Path
from reportlab.lib import colors
from reportlab.lib.enums import TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import cm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (
    HRFlowable,
    PageBreak,
    Paragraph,
    Preformatted,
    SimpleDocTemplate,
    Spacer,
)

BASE = Path(__file__).parent
SRC = BASE / "LAYIHE-TAM-IZAH.txt"
OUT = BASE / "LAYIHE-TAM-IZAH.pdf"

FONT_DIR = Path(r"C:\Windows\Fonts")
pdfmetrics.registerFont(TTFont("Arial", str(FONT_DIR / "arial.ttf")))
pdfmetrics.registerFont(TTFont("Arial-Bold", str(FONT_DIR / "arialbd.ttf")))
pdfmetrics.registerFont(TTFont("Consolas", str(FONT_DIR / "consola.ttf")))


def build_styles():
    styles = getSampleStyleSheet()
    styles.add(
        ParagraphStyle(
            name="DocTitle",
            fontName="Arial-Bold",
            fontSize=16,
            leading=20,
            textColor=colors.HexColor("#1a2744"),
            spaceAfter=10,
        )
    )
    styles.add(
        ParagraphStyle(
            name="Section",
            fontName="Arial-Bold",
            fontSize=12,
            leading=15,
            textColor=colors.HexColor("#0d4f7c"),
            spaceBefore=14,
            spaceAfter=8,
        )
    )
    styles.add(
        ParagraphStyle(
            name="Body",
            fontName="Arial",
            fontSize=9.5,
            leading=13,
            textColor=colors.HexColor("#1e293b"),
            spaceAfter=4,
        )
    )
    styles.add(
        ParagraphStyle(
            name="CodeBlock",
            fontName="Consolas",
            fontSize=7.5,
            leading=10,
            textColor=colors.HexColor("#0f172a"),
            backColor=colors.HexColor("#f1f5f9"),
            leftIndent=6,
            rightIndent=6,
            spaceBefore=4,
            spaceAfter=8,
        )
    )
    return styles


def escape_xml(text: str) -> str:
    return (
        text.replace("&", "&amp;")
        .replace("<", "&lt;")
        .replace(">", "&gt;")
    )


def is_separator(line: str) -> bool:
    s = line.strip()
    return len(s) >= 20 and set(s) <= {"=", "-", "_", " "}


def is_section_title(line: str) -> bool:
    s = line.strip()
    if not s or is_separator(s):
        return False
    if s.startswith("ADDIM ") or s.startswith("No |") or s.startswith("---|"):
        return False
    if s[0].isdigit() and ". " in s[:4]:
        return False
    upper_ratio = sum(1 for c in s if c.isupper()) / max(len([c for c in s if c.isalpha()]), 1)
    keywords = (
        "BOLME",
        "LAYIHE",
        "MEQSEDI",
        "TELABI",
        "PARAMETR",
        "VM-LAR",
        "SEBEKE",
        "YOXLAMA",
        "SKRIPT",
        "PROBLEMLER",
        "CEDVELI",
        "DEMO",
    )
    return any(k in s.upper() for k in keywords) or (upper_ratio > 0.65 and len(s) < 80)


def parse_blocks(lines):
    blocks = []
    i = 0
    while i < len(lines):
        line = lines[i]
        if is_separator(line):
            i += 1
            continue

        if is_section_title(line.strip()):
            title = line.strip()
            i += 1
            body = []
            while i < len(lines) and not (is_separator(lines[i]) or is_section_title(lines[i].strip())):
                body.append(lines[i].rstrip("\n"))
                i += 1
            blocks.append(("section", title, body))
            continue

        if line.strip().startswith("ADDIM "):
            title = line.strip()
            i += 1
            body = []
            while i < len(lines) and not (
                is_separator(lines[i])
                or lines[i].strip().startswith("ADDIM ")
                or is_section_title(lines[i].strip())
            ):
                body.append(lines[i].rstrip("\n"))
                i += 1
            blocks.append(("step", title, body))
            continue

        chunk = []
        while i < len(lines) and not is_separator(lines[i]):
            if is_section_title(lines[i].strip()) or lines[i].strip().startswith("ADDIM "):
                break
            chunk.append(lines[i].rstrip("\n"))
            i += 1
        if chunk:
            blocks.append(("body", "", chunk))
    return blocks


def looks_like_code(line: str) -> bool:
    s = line.strip()
    if not s:
        return False
    markers = (
        "New-",
        "Install-",
        "Add-",
        "Set-",
        "Import-",
        "Get-",
        "$",
        "Rename-",
        "ConvertTo-",
        "  ",
        "\\",
        "gpupdate",
        "ipconfig",
        "nslookup",
    )
    return any(s.startswith(m) or m in s for m in markers)


def body_to_flowables(body_lines, styles):
    flow = []
    code_buffer = []
    text_buffer = []

    def flush_text():
        nonlocal text_buffer
        if not text_buffer:
            return
        for tline in text_buffer:
            if tline.strip():
                flow.append(Paragraph(escape_xml(tline), styles["Body"]))
        text_buffer = []

    def flush_code():
        nonlocal code_buffer
        if not code_buffer:
            return
        code_text = "\n".join(code_buffer).rstrip()
        if code_text:
            flow.append(Preformatted(code_text, styles["CodeBlock"]))
        code_buffer = []

    for line in body_lines:
        if looks_like_code(line):
            flush_text()
            code_buffer.append(line.rstrip())
        else:
            flush_code()
            text_buffer.append(line)

    flush_code()
    flush_text()
    return flow


def build_pdf():
    text = SRC.read_text(encoding="utf-8")
    lines = text.splitlines()
    styles = build_styles()

    doc = SimpleDocTemplate(
        str(OUT),
        pagesize=A4,
        leftMargin=1.8 * cm,
        rightMargin=1.8 * cm,
        topMargin=1.8 * cm,
        bottomMargin=1.8 * cm,
        title="System Administrator Final Layihə",
        author="Cavid",
    )

    story = []
    story.append(Paragraph("System Administrator Final Layihə", styles["DocTitle"]))
    story.append(Paragraph("Tam İzah — b17son.local", styles["Body"]))
    story.append(Paragraph("Tələbə: Cavid", styles["Body"]))
    story.append(Spacer(1, 0.3 * cm))
    story.append(HRFlowable(width="100%", thickness=1, color=colors.HexColor("#0ea5a0")))
    story.append(Spacer(1, 0.4 * cm))

    blocks = parse_blocks(lines)
    for idx, (kind, title, body) in enumerate(blocks):
        if kind == "section":
            if idx > 2:
                story.append(Spacer(1, 0.2 * cm))
            story.append(Paragraph(escape_xml(title), styles["Section"]))
            story.extend(body_to_flowables(body, styles))
        elif kind == "step":
            story.append(Paragraph(escape_xml(title), styles["Section"]))
            story.extend(body_to_flowables(body, styles))
        else:
            story.extend(body_to_flowables(body, styles))

    doc.build(story)
    print(f"Created: {OUT}")


if __name__ == "__main__":
    build_pdf()