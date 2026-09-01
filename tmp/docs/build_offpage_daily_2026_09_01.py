from pathlib import Path

from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "output" / "documents" / "Get-Estimates-Off-Page-SEO-Daily-Report-2026-09-01.docx"
LOGO = ROOT / "apps" / "website" / "public" / "get-estimates-logo.png"

# compact_reference_guide preset with named Get Estimates brand overrides.
GREEN, GREEN_2, GREEN_LIGHT = "174A3B", "24745B", "E7F0EC"
GOLD, CREAM, INK = "C49A52", "F5F1E8", "1D2925"
MUTED, LINE, WHITE, AMBER, RED = "60706A", "D5DEDA", "FFFFFF", "B97812", "9B1C1C"


def rgb(value):
    return RGBColor.from_string(value)


def set_run(run, size=11, bold=False, color=INK, italic=False):
    run.font.name = "Calibri"
    fonts = run._element.get_or_add_rPr().rFonts
    fonts.set(qn("w:ascii"), "Calibri")
    fonts.set(qn("w:hAnsi"), "Calibri")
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
    for name, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{name}"))
        if node is None:
            node = OxmlElement(f"w:{name}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def table_geometry(table, widths, indent=120):
    table.autofit = False
    table.alignment = WD_TABLE_ALIGNMENT.LEFT
    tbl_pr = table._tbl.tblPr
    tbl_w = tbl_pr.find(qn("w:tblW")) or OxmlElement("w:tblW")
    if tbl_w.getparent() is None:
        tbl_pr.append(tbl_w)
    tbl_w.set(qn("w:w"), str(sum(widths)))
    tbl_w.set(qn("w:type"), "dxa")
    tbl_ind = tbl_pr.find(qn("w:tblInd")) or OxmlElement("w:tblInd")
    if tbl_ind.getparent() is None:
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
        row._tr.get_or_add_trPr().append(OxmlElement("w:cantSplit"))
        for idx, cell in enumerate(row.cells):
            tc_pr = cell._tc.get_or_add_tcPr()
            tc_w = tc_pr.find(qn("w:tcW")) or OxmlElement("w:tcW")
            if tc_w.getparent() is None:
                tc_pr.append(tc_w)
            tc_w.set(qn("w:w"), str(widths[idx]))
            tc_w.set(qn("w:type"), "dxa")
            set_cell_margins(cell)


def table_borders(table, color=LINE):
    tbl_pr = table._tbl.tblPr
    borders = tbl_pr.find(qn("w:tblBorders")) or OxmlElement("w:tblBorders")
    if borders.getparent() is None:
        tbl_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        node = borders.find(qn(f"w:{edge}")) or OxmlElement(f"w:{edge}")
        if node.getparent() is None:
            borders.append(node)
        node.set(qn("w:val"), "single")
        node.set(qn("w:sz"), "6")
        node.set(qn("w:color"), color)


def add_para(doc, text, style=None, size=None, bold=False, color=INK, after=None, italic=False, align=None):
    p = doc.add_paragraph(style=style)
    p.paragraph_format.line_spacing = 1.25
    if after is not None:
        p.paragraph_format.space_after = Pt(after)
    if align is not None:
        p.alignment = align
    if style == "Heading 1":
        size, bold, color = size or 16, True, GREEN
    elif style == "Heading 2":
        size, bold, color = size or 13, True, GREEN_2
    set_run(p.add_run(text), size=size or 11, bold=bold, color=color, italic=italic)
    return p


def add_bullet(doc, text):
    p = doc.add_paragraph(style="List Bullet")
    p.paragraph_format.left_indent = Inches(0.375)
    p.paragraph_format.first_line_indent = Inches(-0.188)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.25
    set_run(p.add_run(text))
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
    set_run(p.add_run(body), size=10.5)
    return p


def add_matrix(doc, headers, rows, widths, small=False):
    table = doc.add_table(rows=1, cols=len(headers))
    for idx, label in enumerate(headers):
        cell = table.rows[0].cells[idx]
        shade_cell(cell, GREEN)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
        p = cell.paragraphs[0]
        p.paragraph_format.space_after = Pt(0)
        set_run(p.add_run(label), size=8.2 if small else 8.8, bold=True, color=WHITE)
    table.rows[0]._tr.get_or_add_trPr().append(OxmlElement("w:tblHeader"))
    for ridx, values in enumerate(rows):
        cells = table.add_row().cells
        for idx, value in enumerate(values):
            if ridx % 2:
                shade_cell(cells[idx], CREAM)
            p = cells[idx].paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.08
            set_run(p.add_run(str(value)), size=7.7 if small else 8.5, bold=idx == 0,
                    color=GREEN if idx == 0 else INK)
    table_geometry(table, widths)
    table_borders(table)
    doc.add_paragraph().paragraph_format.space_after = Pt(1)
    return table


def page_break(doc):
    doc.add_page_break()


def page_field(paragraph):
    field = OxmlElement("w:fldSimple")
    field.set(qn("w:instr"), "PAGE")
    paragraph._p.append(field)


doc = Document()
section = doc.sections[0]
section.page_width, section.page_height = Inches(8.5), Inches(11)
section.top_margin = section.bottom_margin = section.left_margin = section.right_margin = Inches(1)
section.header_distance = section.footer_distance = Inches(0.45)

normal = doc.styles["Normal"]
normal.font.name, normal.font.size, normal.font.color.rgb = "Calibri", Pt(11), rgb(INK)
normal.paragraph_format.space_after, normal.paragraph_format.line_spacing = Pt(6), 1.25
for name, size, color, before, after in (
    ("Heading 1", 16, GREEN, 18, 10),
    ("Heading 2", 13, GREEN_2, 14, 7),
):
    st = doc.styles[name]
    st.font.name, st.font.size, st.font.bold, st.font.color.rgb = "Calibri", Pt(size), True, rgb(color)
    st.paragraph_format.space_before, st.paragraph_format.space_after = Pt(before), Pt(after)
    st.paragraph_format.keep_with_next = True
lst = doc.styles["List Bullet"]
lst.font.name, lst.font.size = "Calibri", Pt(11)
lst.paragraph_format.space_after, lst.paragraph_format.line_spacing = Pt(4), 1.25

header = section.header.paragraphs[0]
set_run(header.add_run("GET ESTIMATES | DAILY OFF-PAGE SEO REPORT"), size=8.4, bold=True, color=GREEN)
footer = section.footer.paragraphs[0]
footer.alignment = WD_ALIGN_PARAGRAPH.CENTER
set_run(footer.add_run("Plan Days 3-5 | 1 September 2026 | "), size=8, color=MUTED)
page_field(footer)

# Cover: customer_pack pattern.
add_para(doc, "DAILY EXECUTION + VERIFICATION", size=9.5, bold=True, color=GOLD, after=10)
if LOGO.exists():
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(16)
    shape = p.add_run().add_picture(str(LOGO), width=Inches(2.2))
    shape._inline.docPr.set("title", "Get Estimates")
    shape._inline.docPr.set("descr", "Get Estimates company logo")
add_para(doc, "Off-Page SEO Daily Report", size=28, bold=True, color=GREEN, after=5)
add_para(doc, "Compressed execution of Plan Days 3-5", size=14, color=MUTED, after=18)
add_matrix(doc, ["Report date", "Campaign coverage", "Next batch"],
           [["1 September 2026", "Days 1-5 reconciled", "Days 6-8"]], [3120, 3120, 3120])
add_callout(doc, "Executive result",
            "Day 5 is complete at the team-controlled research level. Days 3 and 4 were worked fully where safe, then correctly classified as Blocked/Monitoring because LinkedIn publishing, partner distribution, citation submissions, Search Console export and GA4 export could not be verified without approved access. No outreach, post, form or backlink has been falsely counted.")
add_para(doc, "Progress snapshot", style="Heading 2")
add_matrix(doc, ["Measure", "Status", "Meaning"], [
    ["Plan-days processed", "5 of 30", "Days 1-5 have an evidence status"],
    ["Fully complete", "3 days", "Days 1, 2 and 5"],
    ["Blocked/monitoring", "2 days", "Days 3 and 4 remain in the open-action register"],
    ["Untouched plan-days", "25 days", "Days 6-30"],
    ["Next daily batch", "Days 6-8", "Production, Week 1 review and eligible follow-up"],
], [2800, 1900, 4660])
add_callout(doc, "Outcome boundary",
            "A prepared post is not a published post, a drafted message is not sent outreach, and a public mention is not a verified backlink unless the live destination and link context are checked.", fill=CREAM, accent=GOLD)

page_break(doc)
add_para(doc, "01  Plan Days 3-5 status", style="Heading 1")
add_matrix(doc, ["Plan day", "Work performed today", "Status", "Evidence / blocker"], [
    ["Day 3 - Amplification", "Prepared LinkedIn and partner copy; audited public citations and exact-resource mentions", "Blocked / partial", "No authorization or live post/send receipt; no citation correction submitted"],
    ["Day 4 - Monitoring", "Checked public brand footprint; prepared follow-up sequence; attempted dashboard baseline access", "Monitoring / partial", "Public sources checked; Google dashboards required sign-in"],
    ["Day 5 - Asset research", "Selected topic, audience, structure, methodology, limitations and official source inputs", "Complete", "Approved-ready brief and source list in this report"],
], [1700, 3550, 1700, 2410], small=True)
add_para(doc, "Work completed safely today", style="Heading 2")
for item in (
    "Reverified the live Home Project Planning Checklist title, H1, self-canonical and indexable robots directive.",
    "Confirmed the public LinkedIn company profile, website citation and recent posting activity.",
    "Ran a sampled public search for the exact checklist URL and title; no external indexed placement surfaced.",
    "Prepared amplification copy, partner copy, a two-step follow-up sequence and a monitoring register.",
    "Completed the Pakistan Fabrication Quote-Readiness Guide research brief using official Pakistan sources.",
):
    add_bullet(doc, item)
add_para(doc, "Actions not performed", style="Heading 2")
for item in (
    "No LinkedIn post was published and no partner message was sent.",
    "No directory or citation form was submitted and no third-party account was created.",
    "No Search Console or GA4 figures were exported because the available Google session was signed out.",
    "No backlink, referral increase or ranking improvement was claimed.",
):
    add_bullet(doc, item)

page_break(doc)
add_para(doc, "02  Live verification evidence", style="Heading 1")
add_para(doc, "Owned resource", style="Heading 2")
add_matrix(doc, ["Check", "Verified value", "Result"], [
    ["URL", "https://getestimates.pk/resources/home-project-planning-checklist/", "Live"],
    ["Title", "Home Project Planning Checklist Pakistan | Get Estimates", "Verified"],
    ["H1", "Prepare a clearer home-project brief before requesting estimates", "Verified"],
    ["Canonical", "Self-referencing checklist URL", "Verified"],
    ["Robots", "index,follow with unrestricted snippet/image preview", "Verified"],
], [1700, 5860, 1800])
add_para(doc, "Public footprint sample", style="Heading 2")
add_matrix(doc, ["Source", "Observed evidence", "Classification"], [
    ["LinkedIn", "Company page links to GetEstimates.pk; 138 followers; visible posts at 17h, 3d and 6d", "Verified branded citation"],
    ["Apple App Store", "Official Get Estimates app listing and developer entity visible", "Verified entity citation"],
    ["AppBrain", "Android discovery listing shows version 1.5.1 and website field", "Monitoring"],
    ["AppAgg", "iOS discovery listing shows version 1.5.2, updated 19 Aug 2026", "Monitoring"],
    ["Exact checklist search", "No external indexed result found in the sampled queries", "Zero-change record; not exhaustive"],
], [1800, 5450, 2110], small=True)
add_callout(doc, "Dashboard blocker",
            "Search Console opened to a signed-out Google account chooser. GA4 baseline was therefore not treated as accessible or exported. The project manager must provide an authenticated session or dated exports before traffic/search figures can be verified.", fill=CREAM, accent=AMBER)

page_break(doc)
add_para(doc, "03  Day 3 amplification package", style="Heading 1")
add_para(doc, "Prepared LinkedIn post - not published", style="Heading 2")
add_callout(doc, "Draft copy",
            "Pakistan mein gate, door, window, wardrobe ya ceiling ka estimate tabhi useful hota hai jab project brief clear ho. Get Estimates ne homeowners ke liye ek free printable planning checklist tayyar ki hai jo dimensions, photos, materials, installation scope aur quote comparison ko organize karti hai. Checklist use karein aur har shortlisted professional ko same information dein: https://getestimates.pk/resources/home-project-planning-checklist/?utm_source=linkedin&utm_medium=organic_social&utm_campaign=planning_checklist&utm_content=day3_amplification")
add_para(doc, "Prepared partner-share message - not sent", style="Heading 2")
add_callout(doc, "Partner copy",
            "We published a free Pakistan-focused Home Project Planning Checklist to help homeowners give fabricators and contractors a consistent brief before requesting quotations. If it is useful for your audience, we would value your editorial feedback or a resource mention. No reciprocal link or commercial anchor is requested. Resource: https://getestimates.pk/resources/home-project-planning-checklist/")
add_para(doc, "Citation/reclamation action log", style="Heading 2")
add_matrix(doc, ["Record", "Finding", "Action state"], [
    ["LinkedIn", "Website field and brand description are present", "No correction needed"],
    ["Apple App Store", "Official developer entity and current app description present", "No correction needed"],
    ["AppBrain / AppAgg", "Platform/version differences observed", "Monitor; do not infer an error"],
    ["Exact-resource mentions", "No external indexed checklist placement surfaced", "Promotion required; no reclamation target"],
], [2100, 4550, 2710])

page_break(doc)
add_para(doc, "04  Day 4 monitoring and follow-up setup", style="Heading 1")
add_para(doc, "Monitoring register", style="Heading 2")
add_matrix(doc, ["Area", "Baseline today", "Next verification"], [
    ["Checklist availability", "Live with verified metadata", "Recheck after each promotion wave"],
    ["External checklist links", "None found in sampled indexed search", "Recheck after authorized distribution"],
    ["Public brand citations", "LinkedIn, Apple, AppBrain and AppAgg surfaced", "Check accuracy weekly"],
    ["Search Console", "Blocked by signed-out session", "Export after authenticated access"],
    ["GA4", "No authenticated export available", "Record acquisition baseline after access"],
], [2300, 4300, 2760])
add_para(doc, "Follow-up 1 - schedule only after a delivered send", style="Heading 2")
add_callout(doc, "+4 business-day draft",
            "Just following up with one practical detail: the checklist gives readers a repeatable way to record measurements, site photos, material assumptions and installation scope before comparing quotes. If you cover homeowner planning or construction decisions, I can also provide a short expert note tailored to your article. No reply is needed if it is not relevant.")
add_para(doc, "Follow-up 2 - close the loop", style="Heading 2")
add_callout(doc, "+8 business-day draft",
            "Closing the loop on the planning checklist. If a resource mention is not suitable, no action is needed. If useful, I can send a concise summary or answer one Pakistan-specific quotation-planning question for your readers.", fill=CREAM, accent=GOLD)
add_callout(doc, "Scheduling control",
            "There are no verified delivery records yet, so no follow-up dates were assigned. Dates begin only after an authorized message has a successful delivery timestamp.", fill=CREAM, accent=AMBER)

page_break(doc)
add_para(doc, "05  Day 5 second-asset research brief", style="Heading 1")
add_callout(doc, "Selected asset",
            "Pakistan Fabrication Quote-Readiness Guide: a practical guide for gates, doors, windows, railings and safety grills. It will help homeowners prepare comparable project information without presenting preliminary guidance as structural engineering advice or a final vendor quotation.")
add_para(doc, "Audience and link reason", style="Heading 2")
add_matrix(doc, ["Audience", "Problem solved", "Why publishers may reference it"], [
    ["Homeowners", "Inconsistent dimensions, specifications and exclusions", "Reusable pre-quotation checklist"],
    ["Fabricators", "Incomplete briefs and repeated clarification", "Standardized intake guidance"],
    ["Architects / property media", "Need for practical Pakistan-specific planning content", "Methodology-led reference with official sources"],
], [2200, 3600, 3560])
add_para(doc, "Proposed guide structure", style="Heading 2")
for item in (
    "Define item, location, opening dimensions, quantity and use case.",
    "Record material family, section/profile, thickness or grade where professionally specified.",
    "Separate finish, hardware, glazing/infill, fabrication, delivery and installation.",
    "Document site access, fixing surface, dismantling, scaffolding, electrical work and protection needs.",
    "Request inclusions, exclusions, quantity units, validity period, warranty and change assumptions.",
    "Compare quotations line by line; do not select on total price alone.",
):
    add_bullet(doc, item)
add_para(doc, "Methodology and limitations", style="Heading 2")
add_matrix(doc, ["Method step", "Control"], [
    ["Scope taxonomy", "Use Get Estimates supported fabrication categories and consistent intake fields"],
    ["Price context", "Use dated PBS construction-item data only as market context, never as a final quote"],
    ["Standards context", "Reference PSQCA/PEC sources without reproducing protected standard text"],
    ["Units", "Use explicit SI or trade units and define conversions"],
    ["Professional review", "Require fabricator/site verification; structural and safety decisions stay with qualified professionals"],
    ["Update rule", "Date every price/source check and review the guide quarterly"],
], [2600, 6760])

final_heading = add_para(doc, "06  Sources, blockers and next batch", style="Heading 1")
final_heading.paragraph_format.page_break_before = True
add_para(doc, "Official source list for Day 5", style="Heading 2")
add_matrix(doc, ["Source", "Use in the asset", "URL"], [
    ["Pakistan Bureau of Statistics", "Monthly price context and urban construction-item data", "https://www.pbs.gov.pk/price-statistics/"],
    ["PSQCA Civil Standards", "Relevant doors, windows and structural-steel standards catalogue", "https://www.psqca.com.pk/standardization/division/civil/"],
    ["PSQCA Mechanical Standards", "Carbon/stainless structural-steel standards references", "https://www.psqca.com.pk/standardization/division/mechanical/"],
    ["Pakistan Engineering Council", "Building Code of Pakistan references and safety boundary", "https://www.pec.org.pk/thinktank/building-code-of-pakistan-thinktank/"],
    ["Planning Commission", "BOQ, specification and SI-unit context", "https://pc.gov.pk/uploads/tender/RENOVATION_UPGRADATION_OF_OFFICE_SPACE_OF_6TH_FLOOR_OF_P_BLOCK.pdf"],
], [2200, 3500, 3660], small=True)
add_para(doc, "Open blockers", style="Heading 2")
add_matrix(doc, ["Blocker", "Impact", "Owner / next action"], [
    ["No approved sender/mailbox evidence", "Partner sharing and outreach cannot be counted", "Project manager: confirm owned mailbox and sender"],
    ["No LinkedIn publishing approval", "Prepared post remains a draft", "Project manager: approve account and exact post"],
    ["Google dashboards signed out", "Search/traffic baseline cannot be exported", "Owner: provide authenticated session or exports"],
    ["No delivered outreach records", "Follow-up dates cannot begin", "Start dates after delivery evidence"],
], [2500, 3600, 3260])
add_para(doc, "Next daily batch: Plan Days 6-8", style="Heading 2")
for item in (
    "Day 6: produce the second asset draft, promotion angles and canonical destination plan.",
    "Day 7: issue the Week 1 dashboard and reconcile invalid contacts, blockers and Week 2 segments.",
    "Day 8: send or schedule Follow-up 1 only for contacts with verified delivery evidence; otherwise expand and personalize the eligible pipeline.",
):
    add_bullet(doc, item)
add_callout(doc, "Daily status wording",
            "Five plan-days are now processed and evidence-classified. Three are fully complete; Days 3 and 4 remain open only for approved external actions or authenticated measurement exports. Twenty-five plan-days remain untouched, starting with Day 6.")

doc.core_properties.title = "Get Estimates - Off-Page SEO Daily Report - 1 September 2026"
doc.core_properties.subject = "Plan Days 3-5 execution, verification, blockers and next batch"
doc.core_properties.author = "Get Estimates"
doc.core_properties.keywords = "off-page SEO, daily report, backlinks, monitoring, outreach, Pakistan"
OUT.parent.mkdir(parents=True, exist_ok=True)
doc.save(OUT)
print(OUT)
