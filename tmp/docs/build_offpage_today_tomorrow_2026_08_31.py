from pathlib import Path

from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "output" / "documents" / "Get-Estimates-Off-Page-SEO-Today-Report-and-Tomorrow-Tasks-2026-08-31.docx"
LOGO = ROOT / "apps" / "website" / "public" / "get-estimates-logo.png"

GREEN = "174A3B"
GREEN_2 = "24745B"
GREEN_LIGHT = "E7F0EC"
GOLD = "C49A52"
CREAM = "F5F1E8"
INK = "1D2925"
MUTED = "60706A"
LINE = "D5DEDA"
WHITE = "FFFFFF"


def rgb(value):
    return RGBColor.from_string(value)


def set_run(run, size=10.5, bold=False, color=INK, italic=False):
    run.font.name = "Aptos"
    run._element.get_or_add_rPr().rFonts.set(qn("w:ascii"), "Aptos")
    run._element.get_or_add_rPr().rFonts.set(qn("w:hAnsi"), "Aptos")
    run.font.size = Pt(size)
    run.bold = bold
    run.italic = italic
    run.font.color.rgb = rgb(color)


def shade(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    node = tc_pr.find(qn("w:shd"))
    if node is None:
        node = OxmlElement("w:shd")
        tc_pr.append(node)
    node.set(qn("w:fill"), fill)


def cell_margins(cell, top=80, start=120, bottom=80, end=120):
    tc_pr = cell._tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for edge, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{edge}"))
        if node is None:
            node = OxmlElement(f"w:{edge}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def table_geometry(table, widths, indent=120):
    table.autofit = False
    table.alignment = WD_TABLE_ALIGNMENT.LEFT
    tbl_pr = table._tbl.tblPr
    tbl_w = tbl_pr.find(qn("w:tblW"))
    if tbl_w is None:
        tbl_w = OxmlElement("w:tblW")
        tbl_pr.append(tbl_w)
    tbl_w.set(qn("w:w"), str(sum(widths)))
    tbl_w.set(qn("w:type"), "dxa")
    tbl_ind = tbl_pr.find(qn("w:tblInd"))
    if tbl_ind is None:
        tbl_ind = OxmlElement("w:tblInd")
        tbl_pr.append(tbl_ind)
    tbl_ind.set(qn("w:w"), str(indent))
    tbl_ind.set(qn("w:type"), "dxa")
    grid = table._tbl.tblGrid
    for child in list(grid):
        grid.remove(child)
    for width in widths:
        col = OxmlElement("w:gridCol")
        col.set(qn("w:w"), str(width))
        grid.append(col)
    for row in table.rows:
        for index, cell in enumerate(row.cells):
            tc_pr = cell._tc.get_or_add_tcPr()
            tc_w = tc_pr.find(qn("w:tcW"))
            if tc_w is None:
                tc_w = OxmlElement("w:tcW")
                tc_pr.append(tc_w)
            tc_w.set(qn("w:w"), str(widths[index]))
            tc_w.set(qn("w:type"), "dxa")
            cell_margins(cell)


def table_borders(table, color=LINE, size=6):
    tbl_pr = table._tbl.tblPr
    borders = tbl_pr.find(qn("w:tblBorders"))
    if borders is None:
        borders = OxmlElement("w:tblBorders")
        tbl_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        node = borders.find(qn(f"w:{edge}"))
        if node is None:
            node = OxmlElement(f"w:{edge}")
            borders.append(node)
        node.set(qn("w:val"), "single")
        node.set(qn("w:sz"), str(size))
        node.set(qn("w:color"), color)


def repeat_header(row):
    node = OxmlElement("w:tblHeader")
    node.set(qn("w:val"), "true")
    row._tr.get_or_add_trPr().append(node)


def prevent_split(row):
    row._tr.get_or_add_trPr().append(OxmlElement("w:cantSplit"))


def add_para(doc, text, style=None, size=None, bold=False, color=None, after=6, align=None, italic=False):
    p = doc.add_paragraph(style=style)
    p.paragraph_format.space_after = Pt(after)
    p.paragraph_format.line_spacing = 1.22
    if align is not None:
        p.alignment = align
    if style == "Heading 1":
        size, color, bold = size or 17, color or GREEN, True
    elif style == "Heading 2":
        size, color, bold = size or 13, color or GREEN_2, True
    else:
        size, color = size or 10.5, color or INK
    set_run(p.add_run(text), size=size, bold=bold, color=color, italic=italic)
    return p


def add_bullet(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Inches(0.34)
    p.paragraph_format.first_line_indent = Inches(-0.22)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.2
    set_run(p.add_run(chr(8226) + "  " + text), size=10.3)


def add_table(doc, headers, rows, widths, small=False):
    table = doc.add_table(rows=1, cols=len(headers))
    table_geometry(table, widths)
    table_borders(table)
    repeat_header(table.rows[0])
    prevent_split(table.rows[0])
    for i, header in enumerate(headers):
        cell = table.rows[0].cells[i]
        shade(cell, GREEN)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
        p = cell.paragraphs[0]
        p.paragraph_format.space_after = Pt(0)
        set_run(p.add_run(header), size=8.7 if small else 9.2, bold=True, color=WHITE)
    for row_index, values in enumerate(rows):
        cells = table.add_row().cells
        prevent_split(table.rows[-1])
        for i, value in enumerate(values):
            cell = cells[i]
            if row_index % 2:
                shade(cell, CREAM)
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.08
            set_run(p.add_run(str(value)), size=8.1 if small else 8.8, bold=(i == 0), color=GREEN if i == 0 else INK)
    doc.add_paragraph().paragraph_format.space_after = Pt(1)
    return table


def add_callout(doc, title, body, fill=GREEN_LIGHT, accent=GREEN_2):
    table = doc.add_table(rows=1, cols=1)
    table_geometry(table, [9360])
    table_borders(table, fill, 0)
    prevent_split(table.rows[0])
    cell = table.cell(0, 0)
    shade(cell, fill)
    cell_margins(cell, 160, 180, 160, 180)
    tc_pr = cell._tc.get_or_add_tcPr()
    borders = tc_pr.find(qn("w:tcBorders"))
    if borders is None:
        borders = OxmlElement("w:tcBorders")
        tc_pr.append(borders)
    left = OxmlElement("w:left")
    left.set(qn("w:val"), "single")
    left.set(qn("w:sz"), "28")
    left.set(qn("w:color"), accent)
    borders.append(left)
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(4)
    set_run(p.add_run(title), size=11, bold=True, color=GREEN)
    p2 = cell.add_paragraph()
    p2.paragraph_format.space_after = Pt(0)
    p2.paragraph_format.line_spacing = 1.2
    set_run(p2.add_run(body), size=10)
    doc.add_paragraph().paragraph_format.space_after = Pt(1)


doc = Document()
section = doc.sections[0]
section.page_width = Inches(8.5)
section.page_height = Inches(11)
section.top_margin = Inches(0.72)
section.bottom_margin = Inches(0.72)
section.left_margin = Inches(0.82)
section.right_margin = Inches(0.82)
section.header_distance = Inches(0.42)
section.footer_distance = Inches(0.42)

normal = doc.styles["Normal"]
normal.font.name = "Aptos"
normal.font.size = Pt(10.5)
normal.font.color.rgb = rgb(INK)
normal.paragraph_format.space_after = Pt(6)
normal.paragraph_format.line_spacing = 1.22
for name, size, color, before, after in (
    ("Heading 1", 17, GREEN, 16, 9),
    ("Heading 2", 13, GREEN_2, 12, 6),
):
    style = doc.styles[name]
    style.font.name = "Aptos Display"
    style.font.size = Pt(size)
    style.font.bold = True
    style.font.color.rgb = rgb(color)
    style.paragraph_format.space_before = Pt(before)
    style.paragraph_format.space_after = Pt(after)
    style.paragraph_format.keep_with_next = True
for name in ("List Bullet", "List Bullet 2"):
    style = doc.styles[name]
    style.font.name = "Aptos"
    style.font.size = Pt(10.3)
    style.paragraph_format.left_indent = Inches(0.375)
    style.paragraph_format.first_line_indent = Inches(-0.188)
    style.paragraph_format.space_after = Pt(4)

header = section.header
hp = header.paragraphs[0]
set_run(hp.add_run("GET ESTIMATES | OFF-PAGE SEO DAILY REPORT"), size=8.4, bold=True, color=GREEN)
footer = section.footer
fp = footer.paragraphs[0]
fp.alignment = WD_ALIGN_PARAGRAPH.CENTER
set_run(fp.add_run("Project management update | 31 August 2026 | "), size=8, color=MUTED)
field = OxmlElement("w:fldSimple")
field.set(qn("w:instr"), "PAGE")
fp._p.append(field)

# Page 1 - cover and executive status
add_para(doc, "TODAY REPORT + TOMORROW TASK LIST", size=9.4, bold=True, color=GREEN, after=14, align=WD_ALIGN_PARAGRAPH.CENTER)
if LOGO.exists():
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(24)
    run = p.add_run()
    run.add_picture(str(LOGO), width=Inches(2.25))
    doc.inline_shapes[-1]._inline.docPr.set("descr", "Get Estimates logo")
add_para(doc, "Off-Page SEO", size=28, bold=True, color=GREEN, after=4, align=WD_ALIGN_PARAGRAPH.CENTER)
add_para(doc, "Daily Management Update", size=25, bold=True, color=GREEN, after=9, align=WD_ALIGN_PARAGRAPH.CENTER)
add_para(doc, "Completed today · Scheduled for tomorrow", size=13, color=MUTED, after=20, align=WD_ALIGN_PARAGRAPH.CENTER)
add_table(doc, ["Report date", "Tomorrow", "Campaign status"], [["31 August 2026", "1 September 2026", "Days 1-2 complete; Day 3 ready"]], [2500, 2500, 4360])
add_callout(doc, "Executive result", "Day 2 is complete. The first linkable asset is live, the production URL and sitemap are verified, four public citations were reviewed, and 20 recipient-specific pitches are prepared. No sent outreach or acquired backlink is claimed without evidence.")
add_table(doc, ["Phase", "Status", "Management interpretation"], [
    ["Day 1 - baseline and targets", "Complete", "Technical baseline and qualified opportunity pipeline established"],
    ["Day 2 - production and partners", "Complete", "Live asset, promotion pack, citation audit and partner wave ready"],
    ["Day 3 - outreach launch", "Tomorrow", "Requires authorized sender and delivery evidence"],
], [3000, 1600, 4760])

doc.add_page_break()
guard = doc.add_paragraph()
guard.paragraph_format.space_after = Pt(8)
set_run(guard.add_run("."), size=3, color=WHITE)
# Page 2 - today's report
add_para(doc, "01 Today's off-page SEO report", style="Heading 1")
add_para(doc, "Completed work", style="Heading 2")
for item in (
    "Published the Pakistan-focused Home Project Planning Checklist as a printable, methodology-led linkable resource.",
    "Deployed only the Get Estimates website Hosting target; no functions, Firestore, Storage or other hosting targets were released.",
    "Verified the production resource, self-canonical, raw H1 and sitemap entry.",
    "Completed the promotion package, editorial positioning and recipient-specific UTM convention.",
    "Audited LinkedIn, Apple App Store, APKPure and AppBrain public records.",
    "Prepared 20 partner/editorial targets and five detailed first-wave messages.",
    "Published the 15-page Day 2 completion and verification report.",
):
    add_bullet(doc, item)

add_para(doc, "Live verification evidence", style="Heading 2")
add_table(doc, ["Check", "Evidence", "Status"], [
    ["Resource URL", "https://getestimates.pk/resources/home-project-planning-checklist/", "HTTP 200"],
    ["Canonical", "Exact self-referencing production URL", "Verified"],
    ["Raw content", "Home Project Planning Checklist for Pakistan H1", "Verified"],
    ["Production sitemap", "3,066 URLs; resource URL present", "Verified"],
    ["SEO build/audit", "48 static + 3,018 inspiration detail routes", "Passed"],
    ["Website release", "3,194 files; get-estimates-website target only", "Complete"],
], [2200, 5360, 1800], small=True)

add_para(doc, "Outcome boundary", style="Heading 2")
add_table(doc, ["Outcome", "Today's evidence", "Status"], [
    ["Outreach sent", "No authorized mailbox receipt", "Not claimed"],
    ["New backlink acquired", "No new live publisher placement verified", "Monitoring"],
    ["Referral traffic or ranking change", "Requires GA4/Search Console comparison", "Monitoring"],
], [2900, 4360, 2100])
add_callout(doc, "Why this distinction matters", "Publishing a useful resource and preparing outreach are completed actions. Publisher acceptance, live backlinks, referral traffic and Google ranking changes are external outcomes and must be reported only after direct verification.", fill=CREAM, accent=GOLD)

doc.add_page_break()
guard = doc.add_paragraph()
guard.paragraph_format.space_after = Pt(8)
set_run(guard.add_run("."), size=3, color=WHITE)
# Page 3 - tomorrow task list
add_para(doc, "02 Tomorrow's task list", style="Heading 1")
add_para(doc, "Day 3 objective", style="Heading 2")
add_callout(doc, "Launch controlled outreach", "Send the verified 20-recipient wave from an authorized Get Estimates mailbox, record delivery evidence, schedule follow-ups and close the day with a verification report. Do not request paid, reciprocal or manipulated links.")
add_table(doc, ["Time (PKT)", "Priority task", "Required evidence", "Owner/state"], [
    ["08:45-09:00", "Confirm sender name, mailbox and approval", "Named sender + accessible owned mailbox", "PM / required"],
    ["09:00-09:30", "Reverify all 20 recipient contact routes", "Current URL, recipient and route logged", "SEO / ready"],
    ["09:30-11:00", "Send first 10 personalized messages", "Timestamp, subject and delivery state", "SEO / blocked until approval"],
    ["11:00-11:30", "Log bounces and correct invalid contacts", "Bounce reason and replacement route", "SEO"],
    ["12:30-14:00", "Send remaining 10 messages", "Timestamp, subject and delivery state", "SEO / blocked until approval"],
    ["14:00-14:30", "Submit approved partner forms where email is unavailable", "Submission receipt or confirmation page", "SEO / approval required"],
    ["14:30-15:15", "Publish LinkedIn amplification post", "Live post URL and tracked resource link", "Marketing / approval required"],
    ["15:15-16:00", "Schedule follow-ups for +4 and +8 business days", "Calendar or tracker dates", "SEO"],
    ["16:00-16:30", "Check brand mentions and live backlinks", "Source URL or explicit zero-change record", "SEO"],
    ["16:30-17:00", "Issue Day 3 verification report", "Complete/verified/monitoring/blocked table", "SEO"],
], [1350, 3450, 3000, 1560], small=True)

add_para(doc, "Tomorrow's measurable targets", style="Heading 2")
add_table(doc, ["Metric", "Target", "Counting rule"], [
    ["Contacts reverified", "20", "Current public page or address checked"],
    ["Personalized outreach sent", "20", "Sent timestamp or form receipt required"],
    ["Delivery records complete", "100%", "Sent, delivered, bounced or failed recorded"],
    ["Follow-ups scheduled", "All delivered messages", "+4 and +8 business-day dates"],
    ["Backlinks claimed", "Only verified live placements", "Publisher URL and destination checked"],
], [2900, 2200, 4260])

# Page 4 - controls and fallback
page4_heading = add_para(doc, "03 Tomorrow controls and fallback plan", style="Heading 1")
page4_heading.paragraph_format.page_break_before = True
add_para(doc, "Required approvals before external action", style="Heading 2")
for item in (
    "Owned Get Estimates mailbox and accountable sender name.",
    "Approval to send the 20 prepared partner/editorial messages.",
    "Approval for any third-party form submission or LinkedIn publication.",
    "No payment, reciprocal-link promise, account creation or bulk automation without separate approval.",
):
    add_bullet(doc, item)

add_para(doc, "If sending access is not available", style="Heading 2")
add_table(doc, ["Fallback task", "Tomorrow deliverable", "Acceptance evidence"], [
    ["Expand opportunity database", "25 additional relevant prospects", "Direct source URL, contact route, score and angle"],
    ["Prepare full message bodies", "20 final target-specific email/form drafts", "Recipient reference, CTA and tracked URL"],
    ["Build second asset brief", "Pakistan Fabrication Planning Guide outline", "Audience, sections, methodology and promotion targets"],
    ["Reverify citations", "Fresh LinkedIn/store/aggregator status", "URLs and accuracy decision"],
    ["Create follow-up templates", "Two non-pushy follow-ups", "+4 and +8 day versions"],
], [2900, 3300, 3160], small=True)

add_para(doc, "Definition of Day 3 complete", style="Heading 2")
for item in (
    "All 20 recipients have a current verified contact route.",
    "Every authorized send has a timestamp, subject, message version and delivery state.",
    "Bounces and failed forms are recorded rather than silently counted as sent.",
    "Follow-up dates are assigned only to successfully delivered outreach.",
    "No response is counted as a backlink; no backlink is counted without a live source page.",
    "The Day 3 report clearly separates completed work, verified outcomes, monitoring and blockers.",
):
    add_bullet(doc, item)

add_callout(doc, "Tomorrow's first decision", "At 08:45 PKT, confirm the sender name and owned mailbox. If approved, execute the 20-message launch. If not, immediately switch to the documented fallback work so the day still produces measurable progress.")

doc.core_properties.title = "Get Estimates - Off-Page SEO Today Report and Tomorrow Task List"
doc.core_properties.subject = "Daily off-page SEO management report for 31 August 2026 and tasks for 1 September 2026"
doc.core_properties.author = "Get Estimates"
doc.core_properties.keywords = "off-page SEO, daily report, task list, outreach, backlinks, Get Estimates"
OUT.parent.mkdir(parents=True, exist_ok=True)
doc.save(OUT)
print(OUT)
