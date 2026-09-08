from pathlib import Path
from datetime import datetime

from PIL import Image, ImageDraw, ImageFont
from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_ALIGN_VERTICAL, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Inches, Pt, RGBColor


BASE = Path(r"C:\Users\laiba\OneDrive\Desktop\Get-Estimates\output\seo\off-page\2026-09-08")
ASSETS = BASE / "management-report-assets"
ASSETS.mkdir(parents=True, exist_ok=True)
DOCX_PATH = BASE / "Get_Estimates_Complete_Off_Page_SEO_Report_2026-09-08.docx"

NAVY = "17324D"
BLUE = "245C7A"
TEAL = "1A8A78"
PALE_BLUE = "EAF3F7"
PALE_TEAL = "EAF6F3"
PALE_GRAY = "F4F6F8"
MID_GRAY = "D9D9D9"
DARK = "1F2933"
MUTED = "5E6C7A"
AMBER = "E4A11B"
RED = "C94A4A"
GREEN = "2D8C67"


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), fill)


def set_cell_margins(cell, top=110, start=120, bottom=110, end=120):
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for m, v in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{m}"))
        if node is None:
            node = OxmlElement(f"w:{m}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(v))
        node.set(qn("w:type"), "dxa")


def set_cell_border(cell, color=MID_GRAY, size="6"):
    tc_pr = cell._tc.get_or_add_tcPr()
    borders = tc_pr.first_child_found_in("w:tcBorders")
    if borders is None:
        borders = OxmlElement("w:tcBorders")
        tc_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        tag = qn(f"w:{edge}")
        element = borders.find(tag)
        if element is None:
            element = OxmlElement(f"w:{edge}")
            borders.append(element)
        element.set(qn("w:val"), "single")
        element.set(qn("w:sz"), size)
        element.set(qn("w:color"), color)


def set_repeat_table_header(row):
    tr_pr = row._tr.get_or_add_trPr()
    tbl_header = OxmlElement("w:tblHeader")
    tbl_header.set(qn("w:val"), "true")
    tr_pr.append(tbl_header)


def set_col_widths(table, widths_cm):
    for row in table.rows:
        for idx, width in enumerate(widths_cm):
            row.cells[idx].width = Cm(width)


def add_page_number(paragraph):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    run = paragraph.add_run("   |   Page ")
    run.font.size = Pt(8)
    fld_char1 = OxmlElement("w:fldChar")
    fld_char1.set(qn("w:fldCharType"), "begin")
    instr_text = OxmlElement("w:instrText")
    instr_text.set(qn("xml:space"), "preserve")
    instr_text.text = "PAGE"
    fld_char2 = OxmlElement("w:fldChar")
    fld_char2.set(qn("w:fldCharType"), "end")
    run._r.append(fld_char1)
    run._r.append(instr_text)
    run._r.append(fld_char2)


def style_run(run, size=None, bold=None, color=None, font="Aptos"):
    run.font.name = font
    run._element.get_or_add_rPr().rFonts.set(qn("w:ascii"), font)
    run._element.get_or_add_rPr().rFonts.set(qn("w:hAnsi"), font)
    if size is not None:
        run.font.size = Pt(size)
    if bold is not None:
        run.bold = bold
    if color is not None:
        run.font.color.rgb = RGBColor.from_string(color)


def add_body(doc, text, bold_lead=None, space_after=5, keep=False):
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(space_after)
    p.paragraph_format.line_spacing = 1.12
    p.paragraph_format.keep_together = keep
    if bold_lead and text.startswith(bold_lead):
        r1 = p.add_run(bold_lead)
        style_run(r1, 10.2, True, DARK)
        r2 = p.add_run(text[len(bold_lead):])
        style_run(r2, 10.2, False, DARK)
    else:
        r = p.add_run(text)
        style_run(r, 10.2, False, DARK)
    return p


def add_bullet(doc, text, level=0):
    p = doc.add_paragraph(style="List Bullet" if level == 0 else "List Bullet 2")
    p.paragraph_format.space_after = Pt(2.5)
    p.paragraph_format.line_spacing = 1.05
    r = p.add_run(text)
    style_run(r, 9.8, False, DARK)
    return p


def add_table(doc, headers, rows, widths=None, font_size=8.8, header_fill=NAVY):
    table = doc.add_table(rows=1, cols=len(headers))
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = False
    table.style = "Table Grid"
    hdr = table.rows[0]
    set_repeat_table_header(hdr)
    for i, header in enumerate(headers):
        cell = hdr.cells[i]
        cell.text = str(header)
        set_cell_shading(cell, header_fill)
        set_cell_border(cell)
        set_cell_margins(cell, 125, 120, 125, 120)
        cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
        p = cell.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_after = Pt(0)
        for run in p.runs:
            style_run(run, font_size, True, "FFFFFF")
    for ridx, row_data in enumerate(rows):
        row = table.add_row()
        fill = "FFFFFF" if ridx % 2 == 0 else PALE_BLUE
        for i, value in enumerate(row_data):
            cell = row.cells[i]
            cell.text = str(value)
            set_cell_shading(cell, fill)
            set_cell_border(cell)
            set_cell_margins(cell)
            cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.0
            if i > 0 and len(str(value)) < 24:
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            for run in p.runs:
                style_run(run, font_size, False, DARK)
    if widths:
        set_col_widths(table, widths)
    doc.add_paragraph().paragraph_format.space_after = Pt(1)
    return table


def add_caption(doc, text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(8)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    style_run(r, 8.5, False, MUTED)
    r.italic = True


def add_chart(doc, path, width=6.45):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(2)
    p.paragraph_format.keep_together = True
    p.add_run().add_picture(str(path), width=Inches(width))


def new_page(doc):
    doc.add_page_break()


FONT_REGULAR = r"C:\Windows\Fonts\arial.ttf"
FONT_BOLD = r"C:\Windows\Fonts\arialbd.ttf"


def font(size, bold=False):
    return ImageFont.truetype(FONT_BOLD if bold else FONT_REGULAR, size)


def draw_horizontal_chart(path, title, labels, values, colors, maximum, value_labels=None, unit_label=""):
    width, height = 1700, 740
    image = Image.new("RGB", (width, height), "white")
    draw = ImageDraw.Draw(image)
    draw.text((58, 38), title, fill=f"#{NAVY}", font=font(42, True))
    left, right, top, bottom = 520, 1600, 145, 650
    grid_font = font(22)
    for tick in range(0, maximum + 1, max(1, maximum // 5)):
        x = left + (right - left) * tick / maximum
        draw.line((x, top, x, bottom), fill="#E7EBEF", width=2)
        label = f"{tick}{unit_label}"
        tw = draw.textbbox((0, 0), label, font=grid_font)[2]
        draw.text((x - tw/2, bottom + 18), label, fill="#5E6C7A", font=grid_font)
    row_h = (bottom - top) / len(labels)
    for i, (label, value, color) in enumerate(zip(labels, values, colors)):
        cy = top + row_h * (i + 0.5)
        draw.text((58, cy - 16), label, fill="#273747", font=font(25))
        bar_end = left + (right - left) * value / maximum
        draw.rounded_rectangle((left, cy - 24, max(left + 3, bar_end), cy + 24), radius=10, fill=f"#{color}")
        shown = value_labels[i] if value_labels else str(value)
        draw.text((min(bar_end + 16, right - 120), cy - 16), shown, fill="#1F2933", font=font(24, True))
    image.save(path, quality=95)


def wrap_label(draw, text, max_width, text_font):
    words = text.split()
    lines, current = [], ""
    for word in words:
        trial = f"{current} {word}".strip()
        if draw.textbbox((0, 0), trial, font=text_font)[2] <= max_width:
            current = trial
        else:
            if current:
                lines.append(current)
            current = word
    if current:
        lines.append(current)
    return lines


def draw_vertical_chart(path, title, labels, values, colors, maximum, y_label):
    width, height = 1700, 760
    image = Image.new("RGB", (width, height), "white")
    draw = ImageDraw.Draw(image)
    draw.text((58, 38), title, fill=f"#{NAVY}", font=font(42, True))
    left, right, top, bottom = 130, 1630, 150, 590
    grid_font = font(21)
    tick_step = max(1, maximum // 5)
    for tick in range(0, maximum + 1, tick_step):
        y = bottom - (bottom - top) * tick / maximum
        draw.line((left, y, right, y), fill="#E7EBEF", width=2)
        draw.text((72, y - 13), str(tick), fill="#5E6C7A", font=grid_font)
    draw.text((26, top - 5), y_label, fill="#5E6C7A", font=font(20))
    slot = (right - left) / len(labels)
    bar_width = slot * 0.54
    for i, (label, value, color) in enumerate(zip(labels, values, colors)):
        cx = left + slot * (i + 0.5)
        bar_top = bottom - (bottom - top) * value / maximum
        draw.rounded_rectangle((cx - bar_width/2, bar_top, cx + bar_width/2, bottom), radius=10, fill=f"#{color}")
        value_text = str(value)
        vb = draw.textbbox((0, 0), value_text, font=font(25, True))
        draw.text((cx - (vb[2]-vb[0])/2, max(top, bar_top - 38)), value_text, fill="#1F2933", font=font(25, True))
        lines = wrap_label(draw, label, slot - 18, font(20))
        for j, line in enumerate(lines[:2]):
            tb = draw.textbbox((0, 0), line, font=font(20))
            draw.text((cx - (tb[2]-tb[0])/2, bottom + 18 + j*25), line, fill="#34495E", font=font(20))
    image.save(path, quality=95)


status_chart = ASSETS / "workstream_completion.png"
draw_horizontal_chart(
    status_chart,
    "Off Page SEO Workstream Completion",
    ["Measurement and controls", "Citations and local presence", "Editorial outreach", "Earned authority", "Reviews and community"],
    [70, 30, 35, 7, 5],
    [TEAL, BLUE, AMBER, RED, RED],
    100,
    ["70%", "30%", "35%", "7%", "5%"],
    "%",
)

today_chart = ASSETS / "today_link_classification.png"
draw_horizontal_chart(
    today_chart,
    "Classification of 132 Supplied Pages",
    ["Direct working links", "Tier or network only", "No relevant link"],
    [21, 99, 12],
    [TEAL, AMBER, RED],
    110,
    ["21  (16%)", "99  (75%)", "12  (9%)"],
)

inventory_chart = ASSETS / "full_inventory.png"
draw_vertical_chart(
    inventory_chart,
    "Current Supplied Link Inventory 264 Pages",
    ["Direct working", "Tier only", "No relevant link", "Malformed destination"],
    [21, 198, 24, 21],
    [TEAL, AMBER, RED, "8C5E9B"],
    220,
    "Pages",
)

funnel_chart = ASSETS / "outreach_funnel.png"
draw_vertical_chart(
    funnel_chart,
    "Editorial Outreach Funnel",
    ["Qualified prospects", "Prepared messages", "Email attempts", "Acceptances", "Placements"],
    [40, 24, 21, 0, 0],
    [BLUE, "3B7897", "60A0B8", "D6DEE4", "D6DEE4"],
    45,
    "Count",
)


doc = Document()
section = doc.sections[0]
section.page_width = Cm(21.0)
section.page_height = Cm(29.7)
section.top_margin = Cm(1.7)
section.bottom_margin = Cm(1.6)
section.left_margin = Cm(1.8)
section.right_margin = Cm(1.8)

styles = doc.styles
styles["Normal"].font.name = "Aptos"
styles["Normal"]._element.rPr.rFonts.set(qn("w:ascii"), "Aptos")
styles["Normal"]._element.rPr.rFonts.set(qn("w:hAnsi"), "Aptos")
styles["Normal"].font.size = Pt(10.2)
styles["Normal"].font.color.rgb = RGBColor.from_string(DARK)

title_style = styles["Title"]
title_style.font.name = "Aptos Display"
title_style._element.rPr.rFonts.set(qn("w:ascii"), "Aptos Display")
title_style._element.rPr.rFonts.set(qn("w:hAnsi"), "Aptos Display")
title_style.font.size = Pt(29)
title_style.font.bold = True
title_style.font.color.rgb = RGBColor(0, 0, 0)
title_style.paragraph_format.space_after = Pt(12)

for style_name, size in (("Heading 1", 18), ("Heading 2", 13)):
    st = styles[style_name]
    st.font.name = "Aptos Display"
    st._element.rPr.rFonts.set(qn("w:ascii"), "Aptos Display")
    st._element.rPr.rFonts.set(qn("w:hAnsi"), "Aptos Display")
    st.font.size = Pt(size)
    st.font.bold = True
    st.font.color.rgb = RGBColor(0, 0, 0)
    st.paragraph_format.space_before = Pt(10)
    st.paragraph_format.space_after = Pt(6)
    st.paragraph_format.keep_with_next = True

# Header and footer
header = section.header
hp = header.paragraphs[0]
hp.alignment = WD_ALIGN_PARAGRAPH.RIGHT
hr = hp.add_run("GET ESTIMATES  |  OFF PAGE SEO")
style_run(hr, 8, True, MUTED)
footer = section.footer
ft = footer.paragraphs[0]
fr = ft.add_run("Management report  |  8 September 2026")
style_run(fr, 8, False, MUTED)
add_page_number(ft)

# Cover
p = doc.add_paragraph()
p.paragraph_format.space_before = Pt(48)
p.paragraph_format.space_after = Pt(10)
r = p.add_run("GET ESTIMATES")
style_run(r, 11, True, TEAL)

doc.add_paragraph("Complete Off Page SEO Performance Report", style="Title")
sub = doc.add_paragraph()
sub.paragraph_format.space_after = Pt(26)
sr = sub.add_run("Evidence based management update for the Project Manager")
style_run(sr, 14, False, MUTED)

add_table(doc, ["Reporting date", "Website", "Prepared for"], [["8 September 2026", "getestimates.pk", "Project Manager"]], [4.0, 6.2, 6.8], 9.5)

doc.add_paragraph().paragraph_format.space_after = Pt(24)
opening = doc.add_paragraph()
opening.paragraph_format.space_after = Pt(10)
opening.paragraph_format.line_spacing = 1.2
orun = opening.add_run("Management conclusion")
style_run(orun, 15, True, DARK)

add_body(doc, "The current management-weighted off-page SEO completion is 25%. Measurement, link verification and outreach preparation are established, but earned authority is still at an early stage. Only one backlink currently meets the accepted authority standard, while editorial acceptances and confirmed placements remain at zero.", space_after=10)
add_body(doc, "The 132 pages supplied today were used and fully audited. All are live, but only 21 link directly to the Get Estimates website. The network pattern, limited independent search visibility and lack of Search Console confirmation mean these links should be monitored rather than reported as earned authority.", space_after=14)

key = doc.add_paragraph()
key.paragraph_format.space_before = Pt(8)
key.paragraph_format.space_after = Pt(5)
kr = key.add_run("Key management recommendation")
style_run(kr, 11, True, TEAL)
add_body(doc, "Stop expanding the generated blog and bookmark network. Direct effort toward independent editorial coverage, verified partner mentions, accurate business citations, customer reviews and a linkable homeowner resource.")

new_page(doc)

# Executive scorecard
doc.add_heading("Executive Performance Summary", level=1)
add_body(doc, "This scorecard separates completed operating work from verified market outcomes. Counts are based on direct HTTP checks, live source inspection, the campaign tracker and the latest available Search Console baseline.")

add_table(doc, ["Metric", "Current result", "Management interpretation"], [
    ["Management-weighted completion", "25%", "Foundation exists; authority outcomes remain weak"],
    ["Accepted authority backlinks", "1", "BeBee is the only accepted verified backlink"],
    ["Working direct supplied links", "21", "Technically live but monitor-only network links"],
    ["Live supplied pages tracked", "264", "Volume is high; authority quality is low"],
    ["Live entity and citation profiles", "7", "Accuracy and ownership checks are incomplete"],
    ["Qualified outreach prospects", "40", "Relevant prospect base is prepared"],
    ["Tailored messages prepared", "24", "Four current pitches are ready but not sent"],
    ["Editorial acceptances", "0", "No earned editorial outcome yet"],
    ["Confirmed editorial placements", "0", "No independent publication placement yet"],
], [6.0, 3.2, 7.8], 8.6)

add_chart(doc, status_chart, 6.35)
add_caption(doc, "Figure 1  Management workstream scores used to calculate the 25 percent planning estimate")

add_body(doc, "Scoring note: this is an internal project management measure, not a Google metric or ranking guarantee. The weighted model assigns 15% to measurement and controls, 20% to citations and local presence, 15% to editorial outreach, 35% to earned authority, and 15% to reviews and community signals.", space_after=3)

new_page(doc)

# Today's backlink audit
doc.add_heading("Supplied Backlink Audit", level=1)
add_body(doc, "All 132 supplied URLs were checked on 8 September 2026. Each page was tested for live response, direct Get Estimates destination, anchor text, rel attribute, tier-link behavior and index restrictions.")

add_table(doc, ["Audit measure", "Result", "Evidence decision"], [
    ["Unique URLs supplied", "132", "All processed"],
    ["Unique hostnames", "108", "Broad domain count but repeated platform pattern"],
    ["Live HTTP 2xx pages", "132", "No request failures"],
    ["Direct working Get Estimates links", "21", "Monitor only"],
    ["Tier or network-only links", "99", "Rejected as direct backlink evidence"],
    ["Pages without direct or supplied-tier link", "12", "Rejected"],
    ["Noindex meta detected", "0", "No page-level noindex found"],
    ["Independent search sample", "0 of 4 surfaced", "No sample index visibility"],
    ["New records added today", "124", "Eight supplied URLs already existed"],
], [6.0, 3.5, 7.5], 8.7)

add_chart(doc, today_chart, 6.45)
add_caption(doc, "Figure 2  Only 21 of the 132 supplied pages currently link directly to Get Estimates")

add_body(doc, "Technical observation: the 21 direct links point to https://getestimates.pk/ and the destination returns HTTP 200. No visible nofollow, sponsored or ugc rel attribute was detected. That makes the links technically followable, but it does not establish editorial quality, independent indexing or ranking value.")

new_page(doc)

# Inventory quality
doc.add_heading("Total Link Inventory and Quality", level=1)
add_body(doc, "The master tracker now records 264 supplied live pages. The inventory includes the earlier malformed-link batch and today's corrected direct links. The accepted authority total remains separate to prevent volume from being mistaken for quality.")

add_chart(doc, inventory_chart, 6.45)
add_caption(doc, "Figure 3  Composition of all 264 supplied live pages in the current tracker")

add_table(doc, ["Link group", "Count", "Quality decision", "Reason"], [
    ["Direct working network links", "21", "Monitor only", "Working destination but generated network pattern"],
    ["Tier-only network links", "198", "Reject as direct links", "They point to another supplied network page"],
    ["No relevant outbound link", "24", "Reject", "No usable Get Estimates path"],
    ["Malformed destination", "21", "Reject", "Older pages point to a duplicated 404 URL"],
    ["Accepted authority backlink", "1", "Accept", "BeBee source and destination verified separately"],
], [4.4, 2.0, 3.5, 7.1], 8.4)

doc.add_heading("Risk Assessment", level=2)
add_bullet(doc, "Platform concentration risk: many URLs use the same generated blog and social-bookmark pattern.")
add_bullet(doc, "Indexing uncertainty: a live HTTP response is not proof that Google has indexed or credited the page.")
add_bullet(doc, "Authority risk: the pages do not show independent editorial selection or a genuine relationship with Get Estimates.")
add_bullet(doc, "Reporting risk: counting all live pages as backlinks would materially overstate off-page progress.")
add_bullet(doc, "Recommended control: keep the 21 direct links in monitoring, but do not purchase or create more links from this network.")

new_page(doc)

# Actual work completed
doc.add_heading("Actual Off Page SEO Work Completed", level=1)
add_body(doc, "The work completed today covered verification, campaign governance, prospect research and distribution preparation. No external communication or public submission was made without current recipient approval.")

add_table(doc, ["Workstream", "Completed action", "Verified outcome"], [
    ["Backlink auditing", "Checked 132 supplied URLs and outbound-link behavior", "132 live; 21 direct; 99 tier-only; 12 without relevant link"],
    ["Tracker reconciliation", "Removed overlap and added new evidence rows", "124 new URLs added; eight retained as existing"],
    ["Destination verification", "Checked canonical homepage response", "https://getestimates.pk/ returned HTTP 200"],
    ["Authority baseline", "Rechecked accepted source and destination", "BeBee remains the only accepted verified backlink"],
    ["Email monitoring", "Reviewed recent sent activity, failures and publisher replies", "Zero new failures, replies, acceptances or placements"],
    ["Prospect research", "Assessed Homefixer and Pakistan Construction and Quarry", "Both held back pending quality or free-editorial confirmation"],
    ["Social distribution", "Prepared a useful LinkedIn post draft", "Draft prepared; not published"],
    ["Governance", "Applied paid, reciprocal and authorization controls", "No paid route, reciprocal exchange or unapproved send used"],
], [4.0, 7.0, 6.0], 8.5)

doc.add_heading("Evidence Boundary", level=2)
add_body(doc, "A live source page and a technically working link are recorded as evidence, but they are not automatically accepted as authority. Acceptance requires a working source, a detected link, a working destination, adequate quality and corroborating discovery evidence such as Search Console or independent search visibility.")

new_page(doc)

# Outreach
doc.add_heading("Editorial Outreach and Relationship Building", level=1)
add_body(doc, "The campaign has sufficient preparation to begin controlled outreach, but it has not yet produced an editorial acceptance or confirmed placement. The next improvement depends on sending relevant pitches to approved recipients and earning independent publication decisions.")

add_chart(doc, funnel_chart, 6.45)
add_caption(doc, "Figure 4  Outreach preparation is established but has not converted into accepted placements")

add_table(doc, ["Prepared route", "Contact", "Status", "Required decision"], [
    ["Property and Construction Point", "wali.traders.constructors@gmail.com", "Pitch prepared", "Approve exact recipient before send"],
    ["Archi Times and A plus I", "architimes@gmail.com", "Pitch prepared", "Approve exact recipient before send"],
    ["Enic.Pk", "admin@enic.pk", "Pitch prepared", "Approve exact recipient before send"],
    ["Lahore Centre", "writeforus@lahorecentre.com", "Pitch prepared", "Approve exact recipient before send"],
], [4.4, 5.4, 3.0, 4.2], 8.3)

doc.add_heading("New Research Decisions", level=2)
add_body(doc, "Homefixer.pk was placed on hold because its contributor page uses inconsistent branding and strongly backlink-led copy. Pakistan Construction and Quarry is relevant, but its available contact route emphasizes advertising; it should be used only if a free editorial route is confirmed. Neither prospect was contacted or added to qualified totals.")

add_body(doc, "Dawn Prism remains under monitoring. The first follow-up checkpoint is 9 September 2026. No premature duplicate submission should be made before that checkpoint.")

new_page(doc)

# Complete workstream status
doc.add_heading("Complete Off Page SEO Workstream Status", level=1)
add_table(doc, ["Workstream", "Current status", "Actual evidence", "Next requirement"], [
    ["Backlink measurement", "Active", "Full register and quality rules maintained", "Weekly monitoring and GSC refresh"],
    ["Independent authority links", "Early", "One accepted backlink", "Earn relevant editorial and partner mentions"],
    ["Business citations", "Partial", "Seven live entity or citation profiles", "Verify ownership and consistent business data"],
    ["Trustpilot", "Pending correction", "Public location inconsistency previously identified", "Correct the claimed profile location"],
    ["Google Business Profile", "Pending verification", "Creation previously reported but not refreshed today", "Verify NAP, category, website, services and photos"],
    ["Bing Places", "Pending", "No verified listing evidence", "Create or claim using canonical business information"],
    ["Editorial outreach", "Ready", "40 qualified prospects and 24 prepared messages", "Approve and send the four current pitches"],
    ["Publisher outcomes", "Not achieved", "Zero acceptances and zero placements", "Follow up professionally and improve assets"],
    ["Partner mentions", "Not verified", "No confirmed fabricator or architect partner link", "Select real partners with active websites"],
    ["Customer reviews", "Not established", "No verified review acquisition program", "Request authentic reviews from completed users"],
    ["Social distribution", "Prepared", "LinkedIn presence live and today's post drafted", "Publish consistently after approval"],
    ["Linkable content promotion", "Pending", "No promoted flagship research asset", "Create a useful Pakistan construction planning resource"],
], [3.5, 3.0, 6.1, 4.4], 7.8)

doc.add_heading("Prepared LinkedIn Draft", level=2)
add_body(doc, "Before requesting a construction estimate, prepare seven details: city, plot size, covered area, construction stage, material preference, room and opening quantities, and target timeline. A clear scope makes quotations easier to compare and reduces hidden-cost risk. Organize your requirement with Get Estimates: https://getestimates.pk/")
add_body(doc, "Publication status: prepared only. It was not posted during this reporting run.", bold_lead="Publication status:")

new_page(doc)

# Plan
doc.add_heading("Recommended Action Plan", level=1)
add_body(doc, "The priority is to convert preparation into independent, attributable outcomes while protecting the domain from low-quality link volume.")

add_table(doc, ["Timing", "Priority action", "Success evidence", "Dependency"], [
    ["9 September", "Monitor Dawn Prism checkpoint", "Reply, acceptance, rejection or continued no-response recorded", "None"],
    ["Next 2 business days", "Refresh Search Console external links", "New linking pages or domains confirmed", "Search Console access"],
    ["Next 2 business days", "Approve and send four prepared pitches", "Sent-folder evidence and delivery result", "Exact-recipient approval"],
    ["Week 1", "Correct and verify Trustpilot, GBP and Bing", "Claimed profiles with consistent NAP and website", "Account access and canonical business details"],
    ["Weeks 1 to 2", "Select verified partners for relevant mentions", "Live partner page and working contextual link", "Real partner list and consent"],
    ["Weeks 2 to 3", "Launch an authentic review request process", "New reviews from real completed users", "Customer participation"],
    ["Weeks 2 to 4", "Publish and promote a linkable homeowner resource", "Independent shares, citations or editorial links", "Content and promotion approval"],
    ["Weekly", "Recheck link quality and publisher responses", "Updated evidence register and decisions", "Ongoing monitoring"],
], [3.0, 6.1, 5.1, 3.8], 8.2)

doc.add_heading("Project Manager Decisions Required", level=2)
add_bullet(doc, "Authorize the exact recipients for any of the four prepared outreach emails.")
add_bullet(doc, "Confirm access for Google Business Profile, Bing Places and the claimed Trustpilot account.")
add_bullet(doc, "Provide a list of verified fabricator, architect or construction partners with active websites.")
add_bullet(doc, "Approve a customer review workflow that contacts only real users and does not incentivize sentiment.")
add_bullet(doc, "Approve the position that no further generated network links should be purchased or created.")

doc.add_heading("Expected Timeline", level=2)
add_body(doc, "Controllable foundations can be completed in approximately two to four weeks if access, business information, customer participation and outreach authorization are available. Meaningful editorial placements, verified referring domains and early organic impact commonly require eight to twelve weeks. Stronger sustained authority should be evaluated over four to six months. Publisher decisions, indexing and ranking movement cannot be guaranteed to a fixed date.")

new_page(doc)

# Appendix
doc.add_heading("Evidence Register and Methodology", level=1)
add_body(doc, "Reporting timestamp: 8 September 2026 at 09:44 Pakistan Standard Time. The report combines the direct audit of the supplied URLs, the current master tracker, live website checks, Gmail monitoring and the latest available Search Console baseline.")

add_table(doc, ["Evidence source", "Latest verified state", "Limitation"], [
    ["Direct HTTP audit", "132 of 132 supplied pages returned 2xx", "A live response does not prove indexing or authority"],
    ["Outbound-link inspection", "21 direct links to the canonical homepage", "Generated-network quality remains low"],
    ["Exact-title search sample", "Zero of four sample pages surfaced", "Sample is directional, not an exhaustive index test"],
    ["Search Console baseline", "One external link and one linking domain", "Not refreshed during this run"],
    ["Gmail monitoring", "No new relevant last-day activity", "Only the connected campaign inbox was checked"],
    ["Public source verification", "BeBee and the Get Estimates destination were live", "One source does not establish broad authority"],
], [5.0, 6.1, 5.9], 8.4)

doc.add_heading("Source References", level=2)
for text in [
    "Get Estimates website: https://getestimates.pk/",
    "Accepted BeBee company page: https://bebee.com/pk/companies/get-estimates",
    "Homefixer contributor route: https://homefixer.pk/write-for-us-home-improvement-submit-a-guest-post/",
    "Pakistan Construction and Quarry contact route: https://pcq.com.pk/contact/",
    "Dawn contribution guidelines: https://www.dawn.com/contribution-guidelines/",
]:
    add_bullet(doc, text)

doc.add_heading("Final Management Position", level=2)
add_body(doc, "Off-page SEO activity is operating, measured and documented, but it is not yet complete in outcome terms. The project should report 25% practical completion, one accepted authority backlink, zero editorial placements and 21 low-quality direct network links under monitoring. The next phase must prioritize independent reputation and relationship signals rather than additional network volume.")

doc.core_properties.title = "Get Estimates Complete Off Page SEO Performance Report"
doc.core_properties.subject = "Management update for 8 September 2026"
doc.core_properties.author = "Get Estimates"
doc.core_properties.keywords = "SEO, off-page SEO, backlinks, citations, outreach, Get Estimates"

doc.save(DOCX_PATH)
print(DOCX_PATH)
