from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "output" / "documents" / "Get-Estimates-30-Day-Off-Page-SEO-Plan.docx"
LOGO = ROOT / "apps" / "website" / "public" / "get-estimates-logo.png"

# compact_reference_guide preset with named Get Estimates brand overrides.
GREEN, GREEN_2, GREEN_LIGHT = "174A3B", "24745B", "E7F0EC"
GOLD, CREAM, INK = "C49A52", "F5F1E8", "1D2925"
MUTED, LINE, WHITE, AMBER = "60706A", "D5DEDA", "FFFFFF", "B97812"


def rgb(value):
    return RGBColor.from_string(value)


def set_run(run, size=11, bold=False, color=INK, font="Calibri", italic=False):
    run.font.name = font
    fonts = run._element.get_or_add_rPr().rFonts
    fonts.set(qn("w:ascii"), font)
    fonts.set(qn("w:hAnsi"), font)
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic
    run.font.color.rgb = rgb(color)


def shade_cell(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), fill)


def set_cell_margins(cell, top=80, start=120, bottom=80, end=120):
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


def repeat_header(row):
    node = OxmlElement("w:tblHeader")
    node.set(qn("w:val"), "true")
    row._tr.get_or_add_trPr().append(node)


def prevent_split(row):
    row._tr.get_or_add_trPr().append(OxmlElement("w:cantSplit"))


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
        for idx, cell in enumerate(row.cells):
            tc_pr = cell._tc.get_or_add_tcPr()
            tc_w = tc_pr.find(qn("w:tcW"))
            if tc_w is None:
                tc_w = OxmlElement("w:tcW")
                tc_pr.append(tc_w)
            tc_w.set(qn("w:w"), str(widths[idx]))
            tc_w.set(qn("w:type"), "dxa")
            set_cell_margins(cell)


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


def add_para(doc, text, style=None, size=None, bold=False, color=INK, after=None,
             align=None, italic=False):
    p = doc.add_paragraph(style=style)
    if align is not None:
        p.alignment = align
    if after is not None:
        p.paragraph_format.space_after = Pt(after)
    p.paragraph_format.line_spacing = 1.25
    if style == "Heading 1":
        size, bold, color = size or 16, True, GREEN
    elif style == "Heading 2":
        size, bold, color = size or 13, True, GREEN_2
    elif style == "Heading 3":
        size, bold, color = size or 12, True, GREEN
    set_run(p.add_run(text), size=size or 11, bold=bold, color=color, italic=italic)
    return p


def add_bullet(doc, text, level=0):
    p = doc.add_paragraph(style="List Bullet" if level == 0 else "List Bullet 2")
    p.paragraph_format.left_indent = Inches(0.375 if level == 0 else 0.68)
    p.paragraph_format.first_line_indent = Inches(-0.188)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.25
    set_run(p.add_run(text), size=11)
    return p


def add_callout(doc, title, body, fill=GREEN_LIGHT, accent=GREEN_2):
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Inches(0.08)
    p.paragraph_format.right_indent = Inches(0.08)
    p.paragraph_format.space_before = Pt(4)
    p.paragraph_format.space_after = Pt(10)
    p.paragraph_format.line_spacing = 1.25
    p_pr = p._p.get_or_add_pPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), fill)
    p_pr.append(shd)
    borders = OxmlElement("w:pBdr")
    left = OxmlElement("w:left")
    left.set(qn("w:val"), "single")
    left.set(qn("w:sz"), "24")
    left.set(qn("w:space"), "8")
    left.set(qn("w:color"), accent)
    borders.append(left)
    p_pr.append(borders)
    set_run(p.add_run(title), size=11.5, bold=True, color=GREEN)
    p.add_run().add_break()
    set_run(p.add_run(body), size=10.5, color=INK)
    return p


def add_matrix(doc, headers, rows, widths, small=False, first_col_bold=True):
    table = doc.add_table(rows=1, cols=len(headers))
    table_geometry(table, widths)
    table_borders(table)
    repeat_header(table.rows[0])
    prevent_split(table.rows[0])
    for idx, label in enumerate(headers):
        cell = table.rows[0].cells[idx]
        shade_cell(cell, GREEN)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
        p = cell.paragraphs[0]
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.line_spacing = 1.05
        set_run(p.add_run(label), size=8.2 if small else 8.8, bold=True, color=WHITE)
    for ridx, values in enumerate(rows):
        cells = table.add_row().cells
        prevent_split(table.rows[-1])
        for idx, value in enumerate(values):
            cell = cells[idx]
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            if ridx % 2:
                shade_cell(cell, CREAM)
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.08
            set_run(p.add_run(str(value)), size=7.7 if small else 8.5,
                    bold=first_col_bold and idx == 0,
                    color=GREEN if first_col_bold and idx == 0 else INK)
    table_geometry(table, widths)
    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_after = Pt(1)
    spacer.paragraph_format.line_spacing = Pt(1)
    return table


def new_page_heading(doc, number, title):
    new_section = doc.add_section(WD_SECTION.NEW_PAGE)
    new_section.top_margin = Inches(1)
    new_section.bottom_margin = Inches(1)
    new_section.left_margin = Inches(1)
    new_section.right_margin = Inches(1)
    new_section.header_distance = Inches(0.45)
    new_section.footer_distance = Inches(0.45)
    guard = doc.add_paragraph()
    guard.paragraph_format.space_after = Pt(48 if number in ("01", "06") else 18)
    guard.paragraph_format.line_spacing = Pt(4)
    if number == "01":
        guard.paragraph_format.left_indent = Inches(1)
        set_run(guard.add_run("GET ESTIMATES | 30-DAY OFF-PAGE SEO PLAN"), size=8.4, bold=True, color=GREEN)
    else:
        set_run(guard.add_run("."), size=3, color=WHITE)
    p = add_para(doc, f"{number}  {title}", style="Heading 1")
    if number in ("01", "06"):
        p.paragraph_format.left_indent = Inches(1)
    p.paragraph_format.keep_with_next = True
    return p


def page_field(paragraph):
    field = OxmlElement("w:fldSimple")
    field.set(qn("w:instr"), "PAGE")
    paragraph._p.append(field)


doc = Document()
even_headers = doc.settings.element.find(qn("w:evenAndOddHeaders"))
if even_headers is not None:
    doc.settings.element.remove(even_headers)
section = doc.sections[0]
section.page_width = Inches(8.5)
section.page_height = Inches(11)
section.top_margin = Inches(1)
section.bottom_margin = Inches(1)
section.left_margin = Inches(1)
section.right_margin = Inches(1)
section.header_distance = Inches(0.45)
section.footer_distance = Inches(0.45)

normal = doc.styles["Normal"]
normal.font.name = "Calibri"
normal.font.size = Pt(11)
normal.font.color.rgb = rgb(INK)
normal.paragraph_format.space_before = Pt(0)
normal.paragraph_format.space_after = Pt(6)
normal.paragraph_format.line_spacing = 1.25
for style_name, size, color, before, after in (
    ("Heading 1", 16, GREEN, 18, 10),
    ("Heading 2", 13, GREEN_2, 14, 7),
    ("Heading 3", 12, GREEN, 10, 5),
):
    style = doc.styles[style_name]
    style.font.name = "Calibri"
    style.font.size = Pt(size)
    style.font.bold = True
    style.font.color.rgb = rgb(color)
    style.paragraph_format.space_before = Pt(before)
    style.paragraph_format.space_after = Pt(after)
    style.paragraph_format.keep_with_next = True
for style_name in ("List Bullet", "List Bullet 2"):
    style = doc.styles[style_name]
    style.font.name = "Calibri"
    style.font.size = Pt(11)
    style.paragraph_format.space_after = Pt(4)
    style.paragraph_format.line_spacing = 1.25

header = section.header
set_run(header.paragraphs[0].add_run("GET ESTIMATES | 30-DAY OFF-PAGE SEO PLAN"), size=8.4, bold=True, color=GREEN)
footer = section.footer
fp = footer.paragraphs[0]
fp.alignment = WD_ALIGN_PARAGRAPH.CENTER
set_run(fp.add_run("Campaign plan | September 2026 | "), size=8, color=MUTED)
page_field(fp)

# Cover - customer_pack pattern.
add_para(doc, "OFF-PAGE SEO OPERATING PLAN", size=9.5, bold=True, color=GOLD, after=10)
if LOGO.exists():
    logo_p = doc.add_paragraph()
    logo_p.paragraph_format.space_after = Pt(18)
    shape = logo_p.add_run().add_picture(str(LOGO), width=Inches(2.3))
    shape._inline.docPr.set("title", "Get Estimates")
    shape._inline.docPr.set("descr", "Get Estimates company logo")
add_para(doc, "30-Day Off-Page SEO Plan", size=29, bold=True, color=GREEN, after=6)
add_para(doc, "A one-month authority campaign for ethical backlinks, partner visibility, digital PR and measurable referral growth.", size=13.5, color=MUTED, after=20)
add_matrix(doc, ["Campaign period", "Primary owner", "Completion point"],
           [["1-30 September 2026", "SEO lead + project manager", "Day 30 evidence report"]],
           [3120, 3120, 3120])
add_callout(doc, "Management decision",
            "Replace the previous three-month scope with this 30-day campaign. The team can complete all controlled research, content promotion, outreach, citation, partnership and reporting work during the month. Publisher acceptance, Google processing, referral growth and rankings are measured outcomes, not guaranteed deliverables.")
add_para(doc, "One-month campaign outcome", style="Heading 2")
for item in (
    "A qualified and evidence-backed outreach pipeline is fully worked for one month.",
    "Useful Get Estimates resources are promoted through relevant publishers and partners.",
    "Every email, reply, mention and live backlink is recorded at the correct evidence stage.",
    "The Day 30 report separates completed actions from verified external results and monitoring.",
):
    add_bullet(doc, item)

new_page_heading(doc, "01", "Campaign scope and starting position")
add_callout(doc, "Starting advantage",
            "The campaign begins with Search Console ownership and GA4 configured, a live Home Project Planning Checklist resource, a documented promotion package, and an initial 20-target partner/editorial wave. These reduce setup time and allow outreach to start immediately after sender approval.")
add_para(doc, "Included in the 30-day campaign", style="Heading 2")
for item in (
    "Backlink prospecting, qualification, personalization, sending and follow-up.",
    "Digital PR and promotion of original construction-planning resources.",
    "Partner, supplier, fabricator, architect and property-community outreach.",
    "Legitimate citation correction, brand mention reclamation and broken-link opportunities.",
    "Weekly evidence reporting plus a complete Day 30 management report.",
):
    add_bullet(doc, item)
add_para(doc, "Not treated as a guaranteed one-month result", style="Heading 2")
for item in (
    "A fixed number of publisher-approved backlinks.",
    "Google discovery, crawling, indexing or ranking changes by a specific date.",
    "Traffic, lead or revenue growth before enough data exists.",
    "Any placement requiring a paid followed link, forced exchange or manipulative anchor.",
):
    add_bullet(doc, item)
add_matrix(doc, ["Status", "Meaning", "Evidence"], [
    ["Complete", "A team-controlled action is finished", "Work product, timestamp or tracker row"],
    ["Verified", "An external result was directly checked", "Live source page and destination"],
    ["Monitoring", "The action is done but the outcome needs time", "Dated review record"],
    ["Blocked", "Approval, access or external action is missing", "Named blocker and owner"],
], [1700, 4160, 3500])

new_page_heading(doc, "02", "One-month targets and evidence rules")
add_para(doc, "Team-controlled targets", style="Heading 2")
add_matrix(doc, ["KPI", "30-day target", "Counting rule"], [
    ["Qualified prospects", "100-120", "Relevant site, contact route, angle and score recorded"],
    ["Personalized new outreach", "60-80", "Sent timestamp or form receipt required"],
    ["Follow-up messages", "40-60", "Only delivered contacts; no more than two follow-ups"],
    ["Linkable resources promoted", "2-3", "Canonical live URL plus promotion brief"],
    ["Citation/reclamation actions", "8-15", "Correction, submission or outreach evidence"],
    ["Partner conversations opened", "5-10", "Reply, meeting or explicit next step"],
    ["Weekly reports", "4", "Completed/verified/monitoring/blocked matrix"],
    ["Manipulative links", "0", "Monthly quality audit"],
], [2850, 1900, 4610])
add_para(doc, "External outcome targets - not promises", style="Heading 2")
add_matrix(doc, ["Outcome", "Working target", "Verification"], [
    ["New relevant referring domains", "3-8", "Live source, destination, context and link attribute"],
    ["Brand mentions or coverage", "5-12", "Live page or public post"],
    ["Positive response rate", "8-15%", "Positive replies divided by delivered outreach"],
    ["Referral traffic", "Improvement from baseline", "GA4 acquisition and landing-page data"],
    ["Search visibility", "Directional movement", "Search Console clicks, impressions, CTR and position"],
], [2850, 2100, 4410])
add_callout(doc, "Evidence rule",
            "A sent message is outreach, a positive reply is an opportunity, and only a published page with a checked destination is a verified backlink. Search Console's Links report is a useful sample, not a complete real-time inventory.",
            fill=CREAM, accent=GOLD)

new_page_heading(doc, "03", "Week 1 - launch and first outreach wave")
add_para(doc, "Objective: activate the existing 20-target pipeline and establish clean evidence collection.", italic=True, color=MUTED, after=8)
add_matrix(doc, ["Day/date", "Focus", "Priority actions", "Acceptance evidence"], [
    ["1 | Sep 1", "Approval + first sends", "Confirm owned mailbox and sender; reverify 20 routes; send first 10", "Approval, contact log and 10 send records"],
    ["2 | Sep 2", "Complete launch wave", "Send remaining 10; use approved forms where email is unavailable; log bounces", "20 total delivery states and form receipts"],
    ["3 | Sep 3", "Amplification", "Publish approved LinkedIn post; share resource with partners; start citation corrections", "Live post URL and action log"],
    ["4 | Sep 4", "Monitoring setup", "Check mentions/backlinks; prepare +4 and +8 business-day follow-ups; export baselines", "Monitoring sheet and scheduled dates"],
    ["5 | Sep 5", "Second asset research", "Select Pakistan fabrication/cost topic; gather source inputs; define methodology", "Approved brief and source list"],
    ["6 | Sep 6", "Second asset production", "Draft, review and prepare promotion angles; confirm canonical destination plan", "Reviewed draft and outreach angles"],
    ["7 | Sep 7", "Week 1 review", "Issue dashboard; replace invalid contacts; approve Week 2 segments", "Weekly report and corrected pipeline"],
], [1050, 1750, 4050, 2510], small=True)
add_para(doc, "Week 1 required output", style="Heading 2")
for item in (
    "20 verified first-wave contacts with complete delivery states.",
    "Follow-up dates assigned only to successfully delivered outreach.",
    "Second linkable asset brief approved for production.",
    "Baseline GA4, Search Console and backlink evidence exported or recorded.",
):
    add_bullet(doc, item)

new_page_heading(doc, "04", "Week 2 - expansion, follow-up and partnerships")
add_para(doc, "Objective: work the first follow-up, add 20 strong prospects and deepen partner relevance.", italic=True, color=MUTED, after=8)
add_matrix(doc, ["Day/date", "Focus", "Priority actions", "Acceptance evidence"], [
    ["8 | Sep 8", "Follow-up 1", "Send value-adding follow-up to eligible launch contacts; stop replied/opted-out routes", "Follow-up timestamps and exclusions"],
    ["9 | Sep 9", "Prospect expansion", "Research 20 editorial, resource-page and association targets; score each", "20 scored prospects with page-level angles"],
    ["10 | Sep 10", "Editorial wave", "Send 10 personalized resource/data pitches", "10 delivery records"],
    ["11 | Sep 11", "Partner wave", "Send 10 partner, supplier, fabricator or architect pitches", "10 delivery records"],
    ["12 | Sep 12", "Reclamation", "Find unlinked brand mentions, outdated URLs and broken relevant resources", "Evidence URLs and prioritized actions"],
    ["13 | Sep 13", "Partner story", "Secure interview inputs or draft a joint case-study outline", "Consent/inputs or approved outline"],
    ["14 | Sep 14", "Week 2 review", "Verify live outcomes; report responses, opportunities and blocks", "Weekly report and Week 3 approvals"],
], [1050, 1750, 4050, 2510], small=True)
add_para(doc, "Week 2 required output", style="Heading 2")
for item in (
    "20 new qualified prospects and 20 personalized new messages.",
    "First follow-up wave completed without duplicate or excessive contact.",
    "Reclamation list with live source evidence and specific correction requests.",
    "At least one partner-story or collaboration concept ready for development.",
):
    add_bullet(doc, item)

new_page_heading(doc, "05", "Week 3 - digital PR and authority content")
add_para(doc, "Objective: publish or finalize the second asset, then pitch a focused media and expert wave.", italic=True, color=MUTED, after=8)
add_matrix(doc, ["Day/date", "Focus", "Priority actions", "Acceptance evidence"], [
    ["15 | Sep 15", "Publish asset", "Complete second resource with methodology, limitations and share package", "Live canonical URL or approved publish-ready file"],
    ["16 | Sep 16", "Media list", "Build 20 property, construction, business and architecture media targets", "20 scored targets and relevant articles"],
    ["17 | Sep 17", "Media pitch A", "Send 10 data/resource pitches with one clear reader benefit", "10 delivery records"],
    ["18 | Sep 18", "Citation accuracy", "Correct legitimate profiles and third-party version or description gaps", "Before/after URL or submission receipt"],
    ["19 | Sep 19", "Expert pitch B", "Send 10 expert-commentary or contribution pitches", "10 delivery records"],
    ["20 | Sep 20", "Quality refresh", "Review asset accuracy, responses and weak segments; update pitch language", "QA sign-off and change log"],
    ["21 | Sep 21", "Week 3 review", "Check live coverage, referrals and Search Console trend; plan final wave", "Weekly report and final-wave list"],
], [1050, 1750, 4050, 2510], small=True)
add_para(doc, "Week 3 required output", style="Heading 2")
for item in (
    "Second linkable asset live or formally publish-ready.",
    "20 media/expert prospects qualified and 20 personalized messages sent.",
    "Citation accuracy actions supported by before/after evidence.",
    "All published coverage and backlinks manually opened and verified.",
):
    add_bullet(doc, item)

new_page_heading(doc, "06", "Week 4 - final wave, consolidation and reporting")
week4_objective = add_para(doc, "Objective: complete the final outreach wave, work valid follow-ups and close evidence gaps.", italic=True, color=MUTED, after=8)
week4_objective.paragraph_format.left_indent = Inches(1)
add_matrix(doc, ["Day/date", "Focus", "Priority actions", "Acceptance evidence"], [
    ["22 | Sep 22", "Follow-up 2", "Send final non-pushy follow-up to eligible contacts; close silent sequences", "Final follow-up states"],
    ["23 | Sep 23", "Link-gap research", "Research 20 competitor-gap, resource-page and broken-link opportunities", "20 scored page-level opportunities"],
    ["24 | Sep 24", "Resource wave", "Send 10 resource-page or replacement pitches", "10 delivery records"],
    ["25 | Sep 25", "Partner wave", "Send 10 association, supplier and professional partner pitches", "10 delivery records"],
    ["26 | Sep 26", "Reclamation close", "Complete valid mention/link corrections and record publisher responses", "Resolved/open action register"],
    ["27 | Sep 27", "Asset refresh", "Improve the strongest resource using feedback and add distribution angles", "Revised asset and promotion note"],
    ["28 | Sep 28", "Week 4 review", "Freeze outreach dataset; reconcile sends, replies, links and monitoring", "Reconciled weekly report"],
], [1050, 1750, 4050, 2510], small=True)
add_para(doc, "Week 4 required output", style="Heading 2")
for item in (
    "20 final prospects qualified and 20 personalized messages sent.",
    "All eligible follow-up sequences closed with no more than two follow-ups.",
    "Every reported placement rechecked for source, destination, context and attributes.",
    "Day 30 evidence dataset ready for management review.",
):
    add_bullet(doc, item)

new_page_heading(doc, "07", "Days 29-30 - verification and campaign close")
add_matrix(doc, ["Day", "Closeout work", "Required output"], [
    ["29 | Sep 29", "Run final backlink, mention, referral, citation and response audit. Reconcile duplicates, removed pages, nofollow/sponsored attributes and lost opportunities.", "Signed evidence register with explicit zero-change records where applicable"],
    ["30 | Sep 30", "Compare baseline with Day 30; issue management report; classify every item; approve next-month backlog and owners.", "Final report, dashboard, open-opportunity list and October priorities"],
], [1200, 4960, 3200])
add_para(doc, "Daily operating routine", style="Heading 2")
add_matrix(doc, ["Time (PKT)", "Routine", "Control"], [
    ["09:00", "Check replies, bounces, mentions and due follow-ups", "Update tracker before new sends"],
    ["10:00-12:00", "Research, score and personalize", "Only targets scoring at least 70/100"],
    ["12:30-14:30", "Send approved outreach or submit approved forms", "Record timestamp and delivery state"],
    ["15:00", "Content, partner or citation work", "Keep evidence URL/receipt"],
    ["16:30", "Verify live pages and close daily status", "Never count an unverified backlink"],
], [1600, 4600, 3160])
add_callout(doc, "If mailbox approval is unavailable",
            "Do not send from a personal or unapproved account. Continue prospect research, full-message drafting, asset production, citation verification, backlink monitoring and follow-up planning. Mark sends as Blocked rather than Complete.",
            fill=CREAM, accent=AMBER)

new_page_heading(doc, "08", "Linkable assets and channel playbook")
add_para(doc, "Priority asset portfolio", style="Heading 2")
add_matrix(doc, ["Asset", "Audience", "Link reason", "Month action"], [
    ["Home Project Planning Checklist", "Homeowners, property publishers, partners", "Reusable Pakistan-focused planning resource", "Promote throughout all four weeks"],
    ["Pakistan Fabrication Planning Guide", "Fabricators, suppliers, architects", "Methodology, scope and quote-readiness guidance", "Create and launch in Week 3"],
    ["Material/city cost snapshot", "Media and property communities", "Timely reference with transparent limitations", "Prepare as backup PR angle"],
    ["Partner case study", "Professional and local audiences", "Real collaboration and practical outcomes", "Outline in Week 2; publish when approved"],
], [2500, 2500, 2760, 1600], small=True)
add_para(doc, "Channel rules", style="Heading 2")
add_matrix(doc, ["Channel", "Use", "Do not do"], [
    ["Editorial/media", "Pitch relevant data, expert insight or a useful resource", "Generic mass releases or paid followed coverage"],
    ["Partners", "Offer co-created guides, case studies and transparent attribution", "Demand reciprocal links"],
    ["Resource pages", "Suggest a genuinely better or missing resource", "Force exact-match anchor text"],
    ["Communities/social", "Lead with useful answers and disclose affiliation", "Automate comments or drop irrelevant links"],
    ["Directories/citations", "Use legitimate, accurate business or app records", "Submit to bulk low-quality directory networks"],
], [2100, 3900, 3360])
add_para(doc, "Promotion package required for each asset", style="Heading 2")
for item in (
    "One-sentence reader benefit and target audience.",
    "Transparent methodology, limitations and expert-review status.",
    "Canonical destination URL and recipient-specific UTM convention.",
    "Three outreach angles: editorial, partner and community.",
    "Share image, short social copy and two non-pushy follow-ups.",
):
    add_bullet(doc, item)

new_page_heading(doc, "09", "Outreach procedure and quality controls")
add_para(doc, "Qualification score - 100 points", style="Heading 2")
add_matrix(doc, ["Criterion", "Weight", "Pass condition"], [
    ["Topical relevance", "25", "Construction, property, architecture, suppliers or homeowners"],
    ["Editorial quality", "20", "Original, current content with identifiable ownership"],
    ["Page-level fit", "20", "A specific page benefits from a specific Get Estimates resource"],
    ["Audience/location fit", "15", "Pakistan or relevant professional/homeowner audience"],
    ["Contactability", "10", "Current named contact, editorial route or legitimate form"],
    ["Risk assessment", "10", "No network, hidden, automated, paid-followed or forced-exchange signals"],
], [3000, 1200, 5160])
add_para(doc, "Outreach sequence", style="Heading 2")
for item in (
    "Research the recipient's page, audience and likely content gap.",
    "Score the opportunity; reject anything below 70/100 or failing the risk gate.",
    "Personalize the subject and opening around a specific relevant page.",
    "Offer one useful resource, comment, correction or collaboration - not a ranking request.",
    "Send only after mailbox and message approval; record delivery state immediately.",
    "Follow up once with new value and once to close; stop on reply, opt-out or invalid route.",
    "Verify any resulting placement directly before reporting it as a backlink.",
):
    add_bullet(doc, item)
add_callout(doc, "Automatic rejection",
            "Reject private blog networks, automated link packages, irrelevant directories, hidden or hacked links, guaranteed authority links, paid links that pass ranking credit, excessive exchanges, and repeated exact-match commercial anchors.",
            fill=CREAM, accent=AMBER)
add_para(doc, "Anchor and paid-placement policy", style="Heading 2")
for item in (
    "Prefer Get Estimates, GetEstimates.pk, the plain URL or natural descriptive anchors.",
    "Let independent publishers choose natural wording; never require keyword-rich anchors.",
    "Advertising or paid placements must use rel=sponsored; nofollow is also acceptable where appropriate.",
):
    add_bullet(doc, item)

new_page_heading(doc, "10", "Reporting, acceptance and next-month handoff")
add_para(doc, "Weekly management dashboard", style="Heading 2")
add_matrix(doc, ["Area", "Report each week"], [
    ["Pipeline", "Prospects researched, approved, rejected and remaining"],
    ["Outreach", "Delivered sends, bounces, replies, positive replies and follow-ups due"],
    ["Authority", "Verified links, mentions, citations, lost pages and awaiting publication"],
    ["Traffic", "Referral sessions, engaged sessions, estimate actions and top landing pages"],
    ["Search", "Search Console clicks, impressions, CTR and average position by page/query"],
    ["Quality", "Average prospect score, risky placements rejected and corrections required"],
], [2100, 7260])
add_para(doc, "Day 30 acceptance checklist", style="Heading 2")
for item in (
    "[ ] 100-120 qualified prospects are scored and documented.",
    "[ ] 60-80 authorized personalized outreach messages have delivery evidence, or blockers are recorded.",
    "[ ] All eligible delivered contacts have a closed follow-up status.",
    "[ ] Two to three useful resources are live or promotion-ready with clear methodology.",
    "[ ] Citation, reclamation and partner work has evidence for every claimed action.",
    "[ ] Every claimed backlink has a verified source page, destination, context and attribute status.",
    "[ ] Four weekly reports and the Day 30 comparison are complete.",
    "[ ] No manipulative, paid-followed, automated or forced-exchange links were used.",
    "[ ] Open publisher decisions and Google processing are labeled Monitoring.",
    "[ ] The October backlog has priorities, owners and follow-up dates.",
):
    add_bullet(doc, item)
add_callout(doc, "Final completion wording",
            "After the checklist passes: 'The September 2026 off-page SEO campaign is complete at the team-controlled level.' Add: 'Verified backlinks, referral growth and search movement are reported only where live evidence exists; remaining external outcomes are monitoring.'")
new_page_heading(doc, "A", "Official policy and measurement references")
add_matrix(doc, ["Reference", "Official URL"], [
    ["Google spam policies", "developers.google.com/search/docs/essentials/spam-policies"],
    ["Qualify outbound links", "developers.google.com/search/docs/crawling-indexing/qualify-outbound-links"],
    ["Search Console Links report", "support.google.com/webmasters/answer/9049606"],
    ["Search Console performance reports", "support.google.com/webmasters/answer/10268906"],
], [3000, 6360])

# Normalize every generated section after all page breaks are present.
for sec in doc.sections:
    sec.top_margin = Inches(1)
    sec.bottom_margin = Inches(1)
    sec.left_margin = Inches(1)
    sec.right_margin = Inches(1)
    sec.header_distance = Inches(0.45)
    sec.footer_distance = Inches(0.45)
    sec.different_first_page_header_footer = False
    sec.header.is_linked_to_previous = False
    sec.even_page_header.is_linked_to_previous = False
    sec.footer.is_linked_to_previous = False
    sec.even_page_footer.is_linked_to_previous = False
    for target_header in (sec.header, sec.even_page_header):
        para = target_header.paragraphs[0]
        for child in list(para._p):
            if child.tag != qn("w:pPr"):
                para._p.remove(child)
        set_run(para.add_run("GET ESTIMATES | 30-DAY OFF-PAGE SEO PLAN"), size=8.4, bold=True, color=GREEN)
    for target_footer in (sec.footer, sec.even_page_footer):
        para = target_footer.paragraphs[0]
        for child in list(para._p):
            if child.tag != qn("w:pPr"):
                para._p.remove(child)
        para.alignment = WD_ALIGN_PARAGRAPH.CENTER
        set_run(para.add_run("Campaign plan | September 2026 | "), size=8, color=MUTED)
        page_field(para)
even_headers = doc.settings.element.find(qn("w:evenAndOddHeaders"))
if even_headers is None:
    doc.settings.element.append(OxmlElement("w:evenAndOddHeaders"))

doc.core_properties.title = "Get Estimates - 30-Day Off-Page SEO Plan"
doc.core_properties.subject = "One-month off-page SEO execution and verification plan"
doc.core_properties.author = "Get Estimates"
doc.core_properties.keywords = "off-page SEO, backlinks, digital PR, outreach, partnerships, 30-day plan"
OUT.parent.mkdir(parents=True, exist_ok=True)
doc.save(OUT)
print(OUT)
