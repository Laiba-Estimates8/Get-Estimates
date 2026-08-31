from pathlib import Path
from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "output" / "documents" / "Get-Estimates-3-Day-Off-Page-SEO-Plan.docx"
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
AMBER = "B97812"
RED = "A33E34"


def rgb(value):
    return RGBColor.from_string(value)


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), fill)


def set_cell_margins(cell, top=75, start=120, bottom=75, end=120):
    tc_pr = cell._tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for margin, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{margin}"))
        if node is None:
            node = OxmlElement(f"w:{margin}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def set_repeat_table_header(row):
    tr_pr = row._tr.get_or_add_trPr()
    tbl_header = OxmlElement("w:tblHeader")
    tbl_header.set(qn("w:val"), "true")
    tr_pr.append(tbl_header)


def set_table_geometry(table, widths_dxa, indent=120):
    table.autofit = False
    table.alignment = WD_TABLE_ALIGNMENT.LEFT
    tbl_pr = table._tbl.tblPr
    tbl_w = tbl_pr.find(qn("w:tblW"))
    if tbl_w is None:
        tbl_w = OxmlElement("w:tblW")
        tbl_pr.append(tbl_w)
    tbl_w.set(qn("w:w"), str(sum(widths_dxa)))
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
    for width in widths_dxa:
        col = OxmlElement("w:gridCol")
        col.set(qn("w:w"), str(width))
        grid.append(col)
    for row in table.rows:
        for idx, cell in enumerate(row.cells):
            tc_pr = cell._tc.get_or_add_tcPr()
            tc_w = tc_pr.find(qn("w:tcW"))
            if tc_w is None:
                tc_w = OxmlElement("w:tcW")
                tc_pr.append(tc_w)
            tc_w.set(qn("w:w"), str(widths_dxa[idx]))
            tc_w.set(qn("w:type"), "dxa")
            set_cell_margins(cell)


def set_table_borders(table, color=LINE, size=6):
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


def set_run(run, size=11, bold=False, color=INK, font="Aptos", italic=False):
    run.font.name = font
    run._element.get_or_add_rPr().rFonts.set(qn("w:ascii"), font)
    run._element.get_or_add_rPr().rFonts.set(qn("w:hAnsi"), font)
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic
    run.font.color.rgb = rgb(color)


def add_page_number(paragraph):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    run = paragraph.add_run("Page ")
    set_run(run, size=8.5, color=MUTED)
    fld = OxmlElement("w:fldSimple")
    fld.set(qn("w:instr"), "PAGE")
    paragraph._p.append(fld)


def add_text(doc, text, style=None, bold=False, color=INK, size=None, after=None, align=None, italic=False):
    p = doc.add_paragraph(style=style)
    if align is not None:
        p.alignment = align
    if after is not None:
        p.paragraph_format.space_after = Pt(after)
    r = p.add_run(text)
    set_run(r, size=size or 11, bold=bold, color=color, italic=italic)
    return p


def add_bullet(doc, text, level=0):
    p = doc.add_paragraph(style="List Bullet" if level == 0 else "List Bullet 2")
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.25
    r = p.add_run(text)
    set_run(r, size=10.5)
    return p


def add_number(doc, text):
    p = doc.add_paragraph(style="List Number")
    p.paragraph_format.space_after = Pt(5)
    p.paragraph_format.line_spacing = 1.25
    r = p.add_run(text)
    set_run(r, size=10.5)
    return p


def add_callout(doc, title, body, fill=CREAM, accent=GOLD):
    table = doc.add_table(rows=1, cols=1)
    set_table_geometry(table, [9360], indent=120)
    set_table_borders(table, color=fill, size=0)
    cell = table.cell(0, 0)
    set_cell_shading(cell, fill)
    set_cell_margins(cell, top=150, start=180, bottom=150, end=180)
    tc_pr = cell._tc.get_or_add_tcPr()
    left = OxmlElement("w:tcBorders")
    edge = OxmlElement("w:left")
    edge.set(qn("w:val"), "single")
    edge.set(qn("w:sz"), "28")
    edge.set(qn("w:color"), accent)
    left.append(edge)
    tc_pr.append(left)
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(4)
    set_run(p.add_run(title), size=11, bold=True, color=GREEN)
    p2 = cell.add_paragraph()
    p2.paragraph_format.space_after = Pt(0)
    p2.paragraph_format.line_spacing = 1.2
    set_run(p2.add_run(body), size=10, color=INK)
    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_before = Pt(0)
    spacer.paragraph_format.space_after = Pt(1)
    spacer.paragraph_format.line_spacing = Pt(1)


def add_matrix(doc, headers, rows, widths_dxa, header_fill=GREEN):
    table = doc.add_table(rows=1, cols=len(headers))
    set_table_geometry(table, widths_dxa, indent=120)
    set_table_borders(table)
    hdr = table.rows[0]
    set_repeat_table_header(hdr)
    for i, label in enumerate(headers):
        set_cell_shading(hdr.cells[i], header_fill)
        hdr.cells[i].vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
        p = hdr.cells[i].paragraphs[0]
        p.paragraph_format.space_after = Pt(0)
        set_run(p.add_run(label), size=8.5, bold=True, color=WHITE)
    for ridx, row in enumerate(rows):
        cells = table.add_row().cells
        if ridx % 2 == 1:
            for cell in cells:
                set_cell_shading(cell, CREAM)
        for i, value in enumerate(row):
            cells[i].vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            p = cells[i].paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.1
            set_run(p.add_run(str(value)), size=8.4, bold=(i == 0), color=GREEN if i == 0 else INK)
    set_table_geometry(table, widths_dxa, indent=120)
    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_before = Pt(0)
    spacer.paragraph_format.space_after = Pt(1)
    spacer.paragraph_format.line_spacing = Pt(1)
    return table


def section_heading(doc, number, title):
    p = doc.add_paragraph(style="Heading 1")
    p.paragraph_format.keep_with_next = True
    set_run(p.add_run(f"{number}  {title}"), size=16, bold=True, color=GREEN)
    return p


def page_break(doc):
    doc.add_page_break()


doc = Document()
section = doc.sections[0]
section.page_width = Inches(8.5)
section.page_height = Inches(11)
section.top_margin = Inches(0.82)
section.bottom_margin = Inches(0.74)
section.left_margin = Inches(0.88)
section.right_margin = Inches(0.88)
section.header_distance = Inches(0.38)
section.footer_distance = Inches(0.38)

styles = doc.styles
normal = styles["Normal"]
normal.font.name = "Aptos"
normal._element.rPr.rFonts.set(qn("w:ascii"), "Aptos")
normal._element.rPr.rFonts.set(qn("w:hAnsi"), "Aptos")
normal.font.size = Pt(10.5)
normal.font.color.rgb = rgb(INK)
normal.paragraph_format.space_after = Pt(6)
normal.paragraph_format.line_spacing = 1.25
for name, size, before, after, color in (
    ("Heading 1", 16, 18, 10, GREEN),
    ("Heading 2", 13, 14, 7, GREEN_2),
    ("Heading 3", 11.5, 10, 5, GREEN),
):
    style = styles[name]
    style.font.name = "Aptos Display"
    style._element.rPr.rFonts.set(qn("w:ascii"), "Aptos Display")
    style._element.rPr.rFonts.set(qn("w:hAnsi"), "Aptos Display")
    style.font.size = Pt(size)
    style.font.bold = True
    style.font.color.rgb = rgb(color)
    style.paragraph_format.space_before = Pt(before)
    style.paragraph_format.space_after = Pt(after)
    style.paragraph_format.keep_with_next = True

for name, left, hanging in (("List Bullet", 0.38, 0.19), ("List Number", 0.38, 0.19), ("List Bullet 2", 0.65, 0.19)):
    st = styles[name]
    st.font.name = "Aptos"
    st.font.size = Pt(10.5)
    st.paragraph_format.left_indent = Inches(left)
    st.paragraph_format.first_line_indent = Inches(-hanging)
    st.paragraph_format.space_after = Pt(4)
    st.paragraph_format.line_spacing = 1.25

header = section.header
hp = header.paragraphs[0]
hp.alignment = WD_ALIGN_PARAGRAPH.LEFT
set_run(hp.add_run("GET ESTIMATES  |  OFF-PAGE SEO EXECUTION PLAN"), size=8, bold=True, color=GREEN)
footer = section.footer
fp = footer.paragraphs[0]
fp.text = ""
left = fp.add_run("Prepared for project management  |  31 August 2026")
set_run(left, size=8, color=MUTED)
fp.add_run("\t")
fp.paragraph_format.tab_stops.add_tab_stop(Inches(6.05))
add_page_number(fp)

# Cover
if LOGO.exists():
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(22)
    p.paragraph_format.space_after = Pt(56)
    logo_shape = p.add_run().add_picture(str(LOGO), width=Inches(2.35))
    logo_shape._inline.docPr.set("title", "Get Estimates")
    logo_shape._inline.docPr.set("descr", "Get Estimates company logo")
add_text(doc, "THREE-DAY EXECUTION SPRINT", bold=True, color=GOLD, size=10, after=10, align=WD_ALIGN_PARAGRAPH.CENTER)
add_text(doc, "Off-Page SEO\nCompletion Plan", bold=True, color=GREEN, size=29, after=10, align=WD_ALIGN_PARAGRAPH.CENTER)
add_text(doc, "Get Estimates  |  getestimates.pk", color=MUTED, size=13, after=32, align=WD_ALIGN_PARAGRAPH.CENTER)

add_matrix(doc, ["Sprint", "Owner", "Completion definition"], [[
    "3 working days", "SEO lead + content/outreach support",
    "All controllable setup, assets, prospecting, citations, outreach and measurement tasks completed."
]], [1700, 2550, 5110], header_fill=GREEN)

add_callout(
    doc,
    "Important delivery boundary",
    "The three-day sprint can complete the off-page SEO execution package and launch outreach. It cannot guarantee that third-party publishers will add backlinks, that Google will recrawl them, or that rankings will improve within three days. Those are external outcomes monitored after launch.",
    fill=CREAM,
    accent=GOLD,
)
add_text(doc, "Prepared for the Get Estimates Project Manager", bold=True, color=GREEN, size=10.5, after=2, align=WD_ALIGN_PARAGRAPH.CENTER)
add_text(doc, "Version 1.0  |  31 August 2026", color=MUTED, size=9, after=0, align=WD_ALIGN_PARAGRAPH.CENTER)

page_break(doc)

# Executive plan
section_heading(doc, "01", "Executive plan")
add_text(doc, "Objective", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_text(doc, "Launch a policy-safe authority campaign that makes Get Estimates easier to discover, reference and trust across Pakistan's construction, property, architecture, supplier and homeowner ecosystems.")

add_matrix(doc, ["Workstream", "Three-day output", "Status at handoff"], [
    ("Measurement baseline", "Search Console, GA4 and backlink baseline recorded", "Ready to monitor"),
    ("Linkable asset", "One publish-ready construction-cost resource or data brief", "Ready for promotion"),
    ("Prospect database", "100 qualified publishers, partners and suppliers", "Prioritized"),
    ("Citations", "Core brand records corrected or submitted", "Submitted/verified"),
    ("Outreach", "First 40 personalized pitches sent", "Campaign live"),
    ("Partner activation", "Existing fabricators and suppliers contacted", "Follow-up scheduled"),
    ("Governance", "Link-quality rules, tracker and reporting cadence approved", "Operational"),
], [2050, 4820, 2490])

add_text(doc, "Definition of complete", style="Heading 2", bold=True, color=GREEN_2, size=13)
for item in [
    "The baseline and tracker are complete, with no blank ownership or status fields.",
    "One credible, original asset is live or approved for immediate publishing.",
    "At least 100 prospects are qualified and scored; the first outreach wave is sent.",
    "Existing brand mentions, citations and partner opportunities have been reviewed.",
    "No paid followed links, automated link packages, private blog networks or forced exact-match anchors are used.",
    "Day 7, 14 and 30 follow-ups are assigned, even though external outcomes remain pending.",
]:
    add_bullet(doc, item)

add_callout(doc, "Management decision", "Approve this sprint as completion of the initial off-page SEO implementation. Report acquired backlinks, referral traffic, indexed mentions and ranking changes separately as post-sprint outcomes.", fill=GREEN_LIGHT, accent=GREEN_2)

page_break(doc)

# Day 1
section_heading(doc, "02", "Day 1 - Baseline, targets and assets")
add_text(doc, "Goal: finish all research and create the campaign foundation before outreach begins.", bold=True, color=GREEN, size=10.5)
add_matrix(doc, ["Time", "Action", "Deliverable", "Acceptance check"], [
    ("09:00-10:00", "Export Search Console links/performance and GA4 organic/referral baseline.", "Baseline workbook", "Date range and source recorded"),
    ("10:00-11:30", "Review current backlinks, linked pages, anchors, lost links and suspicious domains.", "Backlink classification", "Every material domain categorized"),
    ("11:30-13:00", "Compare five organic competitors and capture domains linking to two or more.", "Link-gap list", "At least 40 gap prospects"),
    ("14:00-15:30", "Select and outline the first linkable asset.", "Approved asset brief", "Audience, data, URL and CTA defined"),
    ("15:30-17:00", "Build the master outreach tracker and scoring system.", "Campaign tracker", "Owner, score and next action included"),
], [1200, 3350, 2310, 2500])

add_text(doc, "Recommended first asset", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_text(doc, "Pakistan Construction Cost Snapshot: a concise, source-transparent report covering grey structure, finishing, key material prices, city differences, methodology and the date of collection.")
for item in [
    "Use original Get Estimates data only when it is accurate, anonymized and approved.",
    "State geographic coverage, units, collection date, limitations and calculation method.",
    "Include one media-ready chart and a short expert quote.",
    "Link internally to relevant estimate journeys without turning the report into a sales page.",
]:
    add_bullet(doc, item)

add_text(doc, "Prospect categories", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_matrix(doc, ["Category", "Day-1 target", "Examples of opportunity"], [
    ("Property/construction media", "25", "Data citation, expert comment, trend story"),
    ("Architects/design publishers", "20", "Planning guide, design trend or calculator"),
    ("Suppliers/manufacturers", "25", "Partner resource, case study, approved installer page"),
    ("Fabricators/contractors", "20", "Verified partner profile, project story, badge"),
    ("Associations/universities", "10", "Research resource, event or educational reference"),
], [2600, 1550, 5210])

page_break(doc)

# Day 2
top_guard = doc.add_paragraph()
top_guard.paragraph_format.space_before = Pt(0)
top_guard.paragraph_format.space_after = Pt(5)
top_guard.paragraph_format.line_spacing = Pt(2)
section_heading(doc, "03", "Day 2 - Production, citations and partner activation")
add_text(doc, "Goal: publish or finalize the campaign asset and activate the most relevant existing relationships.", bold=True, color=GREEN, size=10.5)
add_matrix(doc, ["Time", "Action", "Deliverable", "Acceptance check"], [
    ("09:00-11:30", "Write and quality-check the linkable asset.", "Publish-ready resource", "Original and source-transparent"),
    ("11:30-12:30", "Confirm the resource URL, title, share image and tracking.", "Promotion package", "Direct URL and UTM rules tested"),
    ("13:30-14:30", "Audit core brand citations for consistent name, URL, phone and description.", "Citation log", "Only relevant, legitimate platforms"),
    ("14:30-15:30", "Find unlinked brand mentions, broken links and outdated Get Estimates URLs.", "Reclamation list", "Evidence URL captured"),
    ("15:30-17:00", "Contact active fabricators, suppliers and professional partners.", "Partner outreach wave", "At least 20 personalized contacts"),
], [1200, 3350, 2310, 2500])

add_text(doc, "Partner offers", style="Heading 2", bold=True, color=GREEN_2, size=13)
for item in [
    "Co-authored project case study with verified costs.",
    "Supplier interview or material-planning guide.",
    "Voluntary 'Find us on Get Estimates' partner badge.",
    "Expert contribution to a city cost report or homeowner checklist.",
]:
    add_bullet(doc, item)

add_callout(doc, "Google Business Profile boundary", "Create a profile only if Get Estimates meets Google's in-person eligibility rules. Online-only and lead-generation businesses are generally ineligible; eligible fabricators may manage their own compliant profiles.", fill=CREAM, accent=AMBER)

add_text(doc, "Link-quality approval score", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_matrix(doc, ["Factor", "Weight", "Approval evidence"], [
    ("Topical relevance", "25", "Construction, property, architecture or homeowners"),
    ("Editorial standards", "20", "Original articles, real authors and review"),
    ("Real audience", "15", "Visible readership or customer relevance"),
    ("Indexed and maintained", "15", "Current pages and stable publishing"),
    ("Contextual placement", "15", "Link fits the content naturally"),
    ("Clean reputation", "10", "No link-selling or spam footprint"),
], [2800, 1100, 5460])
add_text(doc, "Pursue scores of 70 or above. Manually review 50-69. Reject below 50.", bold=True, color=GREEN, size=9.5)

page_break(doc)

# Day 3
section_heading(doc, "04", "Day 3 - Outreach launch and handoff")
add_text(doc, "Goal: launch the campaign, verify every send and leave a measurable follow-up pipeline.", bold=True, color=GREEN, size=10.5)
add_matrix(doc, ["Time", "Action", "Deliverable", "Acceptance check"], [
    ("09:00-10:00", "Prioritize the top 40 prospects and match each to one relevant resource.", "Final send list", "No generic or unrelated targets"),
    ("10:00-12:30", "Write and send personalized editorial/resource pitches.", "20 publisher pitches", "Specific article and reader benefit named"),
    ("13:30-15:00", "Send partner, reclamation and expert-comment pitches.", "20 additional pitches", "Correct recipient and destination URL"),
    ("15:00-16:00", "Verify delivery, update every tracker row and schedule follow-ups.", "Live outreach pipeline", "Day 4 and Day 9 follow-ups assigned"),
    ("16:00-17:00", "Prepare project-manager handoff and risk review.", "Sprint completion report", "Evidence links and owners included"),
], [1200, 3350, 2310, 2500])

add_text(doc, "Day-3 output targets", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_matrix(doc, ["Output", "Minimum", "Evidence"], [
    ("Qualified prospects", "100", "Scored tracker rows"),
    ("Personalized outreach", "40", "Sent date and recipient"),
    ("Partner contacts", "20 included", "Named business/contact"),
    ("Citation/reclamation actions", "10", "Submission or contact evidence"),
    ("Linkable assets", "1", "Live URL or approved final copy"),
    ("Follow-up schedule", "100% of open pitches", "Next-action date"),
], [3000, 1600, 4760])

add_text(doc, "Outreach sequence", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_matrix(doc, ["Step", "Timing", "Action"], [
    ("1", "Day 3", "Send the personalized first message."),
    ("2", "Day 7", "Follow up once with a useful new angle."),
    ("3", "Day 12", "Send the final short follow-up, then close."),
], [900, 1200, 7260])

add_callout(doc, "Do not report links before verification", "A positive reply is not a backlink. Mark a link as acquired only after opening the publisher page, confirming the destination, checking the placement context and recording the live URL.", fill=GREEN_LIGHT, accent=GREEN_2)

page_break(doc)

# Templates
section_heading(doc, "05", "Outreach templates")
add_text(doc, "Resource pitch", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_callout(doc, "Subject: Updated Pakistan construction cost data for your readers", "Hi [Name],\n\nI noticed your article on [specific topic]. Get Estimates has published an updated resource covering [specific data], including [unique feature]. It may help readers alongside your section about [specific section].\n\nThe resource is here: [URL]. I can also provide figures, a chart or a short expert comment.\n\nRegards,\n[Name] | Get Estimates", fill=CREAM, accent=GOLD)

add_text(doc, "Partner pitch", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_callout(doc, "Subject: Get Estimates partner resource for [Business Name]", "Hi [Name],\n\nWe are preparing a practical resource on [topic] for Pakistani homeowners and would like accurate input from experienced [fabricators, suppliers or professionals]. We can include your contribution and link to the most relevant page on your website.\n\nWe can also prepare a joint case study or verified partner profile. Participation is editorial and does not require a followed backlink.\n\nRegards,\n[Name] | Get Estimates", fill=GREEN_LIGHT, accent=GREEN_2)

add_text(doc, "Unlinked mention reclamation", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_callout(doc, "Subject: Source link for your Get Estimates reference", "Hi [Name],\n\nThank you for mentioning Get Estimates in your article. Would you be able to link the mention to the original resource at [URL]? This will help readers access the full methodology and current figures.\n\nThank you,\n[Name] | Get Estimates", fill=CREAM, accent=GOLD)

add_text(doc, "Personalization checklist", style="Heading 2", bold=True, color=GREEN_2, size=13)
for item in [
    "Use the recipient's correct name and role.",
    "Reference one genuine article, page, project or audience need.",
    "Explain why the resource helps their readers.",
    "Link to the single most relevant Get Estimates page.",
    "Avoid exact-match anchor demands, exaggerated claims and artificial urgency.",
]:
    add_bullet(doc, item)

# Governance
section_heading(doc, "06", "Governance, measurement and acceptance")
add_text(doc, "Prohibited tactics", style="Heading 2", bold=True, color=GREEN_2, size=13)
for item in [
    "Buying followed links or paying for ranking credit.",
    "Private blog networks, automated submissions or bulk directory packages.",
    "Sitewide footer links, hidden links or hacked placements.",
    "Mass-produced guest posts and repeated exact-match anchor text.",
    "Incentivized customer reviews or fake accounts.",
    "Excessive reciprocal linking created only to manipulate search rankings.",
]:
    add_bullet(doc, item)

add_text(doc, "Post-sprint monitoring", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_matrix(doc, ["Checkpoint", "Review", "Management output"], [
    ("Day 7", "Replies, live links, citation approvals, referral sessions", "First response report and follow-up wave"),
    ("Day 14", "New referring domains, linked pages, impressions and organic queries", "Quality review and next prospect batch"),
    ("Day 30", "Acquired/lost links, referral conversions, branded/non-branded search", "Outcome report and month-two decision"),
], [1600, 4920, 2840])

add_text(doc, "Sprint acceptance checklist", style="Heading 2", bold=True, color=GREEN_2, size=13)
checks = [
    "Baseline exported and dated",
    "Five competitors reviewed",
    "100 prospects qualified and scored",
    "One asset live or approved",
    "40 personalized pitches sent",
    "Citation and mention actions recorded",
    "All follow-ups scheduled",
    "No prohibited tactics used",
    "Day 7/14/30 owners assigned",
    "Project-manager completion report delivered",
]
for item in checks:
    add_bullet(doc, f"[ ] {item}")

add_callout(doc, "Final status wording", "Initial off-page SEO execution: COMPLETE after all acceptance checks pass. Backlink acquisition, referral growth, Google processing and ranking improvement: MONITORING after the sprint.", fill=GREEN_LIGHT, accent=GREEN_2)

add_text(doc, "Authoritative policy references", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_matrix(doc, ["Reference", "Official URL"], [
    ("Search Essentials", "developers.google.com/search/docs/essentials"),
    ("Spam policies", "developers.google.com/search/docs/essentials/spam-policies"),
    ("Link qualification", "developers.google.com/search/docs/crawling-indexing/qualify-outbound-links"),
    ("Search Console links", "support.google.com/webmasters/answer/9049606"),
    ("Business eligibility", "support.google.com/business/answer/7039811"),
    ("Review guidance", "support.google.com/business/answer/3474122"),
], [2500, 6860])

doc.core_properties.title = "Get Estimates - 3-Day Off-Page SEO Completion Plan"
doc.core_properties.subject = "Off-page SEO execution sprint for project management"
doc.core_properties.author = "Get Estimates"
doc.core_properties.keywords = "SEO, off-page SEO, backlinks, outreach, digital PR, Get Estimates"
OUT.parent.mkdir(parents=True, exist_ok=True)
doc.save(OUT)
print(OUT)
