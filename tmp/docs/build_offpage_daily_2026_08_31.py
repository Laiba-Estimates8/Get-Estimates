from pathlib import Path
from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "output" / "documents" / "Get-Estimates-Off-Page-SEO-Daily-Execution-2026-08-31.docx"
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
RED = "9B1C1C"


def rgb(value):
    return RGBColor.from_string(value)


def set_run(run, size=10.5, bold=False, color=INK, font="Aptos", italic=False):
    run.font.name = font
    rpr = run._element.get_or_add_rPr()
    rpr.rFonts.set(qn("w:ascii"), font)
    rpr.rFonts.set(qn("w:hAnsi"), font)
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


def repeat_header(row):
    tr_pr = row._tr.get_or_add_trPr()
    node = OxmlElement("w:tblHeader")
    node.set(qn("w:val"), "true")
    tr_pr.append(node)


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


def add_para(doc, text, style=None, size=None, bold=False, color=None, after=6, italic=False, align=None):
    p = doc.add_paragraph(style=style)
    p.paragraph_format.space_after = Pt(after)
    p.paragraph_format.line_spacing = 1.25
    if align is not None:
        p.alignment = align
    actual_size = size
    actual_color = color
    actual_bold = bold
    if style == "Heading 1":
        actual_size = actual_size or 16
        actual_color = actual_color or GREEN
        actual_bold = True
    elif style == "Heading 2":
        actual_size = actual_size or 13
        actual_color = actual_color or GREEN_2
        actual_bold = True
    elif style == "Heading 3":
        actual_size = actual_size or 12
        actual_color = actual_color or GREEN
        actual_bold = True
    else:
        actual_size = actual_size or 10.5
        actual_color = actual_color or INK
    set_run(p.add_run(text), size=actual_size, bold=actual_bold, color=actual_color, italic=italic)
    return p


def add_bullet(doc, text):
    p = doc.add_paragraph(style="List Bullet")
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.25
    set_run(p.add_run(text), size=10.5)
    return p


def add_callout(doc, title, body, fill=GREEN_LIGHT, accent=GREEN_2):
    table = doc.add_table(rows=1, cols=1)
    tr_pr = table.rows[0]._tr.get_or_add_trPr()
    tr_pr.append(OxmlElement("w:cantSplit"))
    table_geometry(table, [9360])
    table_borders(table, fill, 0)
    cell = table.cell(0, 0)
    shade(cell, fill)
    cell_margins(cell, 150, 180, 150, 180)
    tc_pr = cell._tc.get_or_add_tcPr()
    tc_borders = tc_pr.find(qn("w:tcBorders"))
    if tc_borders is None:
        tc_borders = OxmlElement("w:tcBorders")
        tc_pr.append(tc_borders)
    edge = OxmlElement("w:left")
    edge.set(qn("w:val"), "single")
    edge.set(qn("w:sz"), "28")
    edge.set(qn("w:color"), accent)
    tc_borders.append(edge)
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(4)
    set_run(p.add_run(title), size=11, bold=True, color=GREEN)
    p2 = cell.add_paragraph()
    p2.paragraph_format.space_after = Pt(0)
    p2.paragraph_format.line_spacing = 1.2
    set_run(p2.add_run(body), size=10)
    doc.add_paragraph().paragraph_format.space_after = Pt(1)


def add_table(doc, headers, rows, widths, small=False):
    table = doc.add_table(rows=1, cols=len(headers))
    table_geometry(table, widths)
    table_borders(table)
    repeat_header(table.rows[0])
    for index, header in enumerate(headers):
        cell = table.rows[0].cells[index]
        shade(cell, GREEN)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
        p = cell.paragraphs[0]
        p.paragraph_format.space_after = Pt(0)
        set_run(p.add_run(header), size=8.6 if small else 9.2, bold=True, color=WHITE)
    for row_index, values in enumerate(rows):
        cells = table.add_row().cells
        for index, value in enumerate(values):
            cell = cells[index]
            if row_index % 2:
                shade(cell, CREAM)
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.1
            set_run(p.add_run(str(value)), size=8.2 if small else 8.8, bold=(index == 0), color=GREEN if index == 0 else INK)
    doc.add_paragraph().paragraph_format.space_after = Pt(1)
    return table


def page_break(doc):
    doc.add_page_break()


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

styles = doc.styles
normal = styles["Normal"]
normal.font.name = "Aptos"
normal._element.rPr.rFonts.set(qn("w:ascii"), "Aptos")
normal._element.rPr.rFonts.set(qn("w:hAnsi"), "Aptos")
normal.font.size = Pt(10.5)
normal.font.color.rgb = rgb(INK)
normal.paragraph_format.space_after = Pt(6)
normal.paragraph_format.line_spacing = 1.25
for style_name, size, color, before, after in (
    ("Heading 1", 16, GREEN, 18, 10),
    ("Heading 2", 13, GREEN_2, 14, 7),
    ("Heading 3", 12, GREEN, 10, 5),
):
    style = styles[style_name]
    style.font.name = "Aptos Display"
    style._element.rPr.rFonts.set(qn("w:ascii"), "Aptos Display")
    style._element.rPr.rFonts.set(qn("w:hAnsi"), "Aptos Display")
    style.font.size = Pt(size)
    style.font.bold = True
    style.font.color.rgb = rgb(color)
    style.paragraph_format.space_before = Pt(before)
    style.paragraph_format.space_after = Pt(after)
    style.paragraph_format.keep_with_next = True
for style_name in ("List Bullet", "List Bullet 2"):
    style = styles[style_name]
    style.font.name = "Aptos"
    style.font.size = Pt(10.5)
    style.paragraph_format.left_indent = Inches(0.375)
    style.paragraph_format.first_line_indent = Inches(-0.188)
    style.paragraph_format.space_after = Pt(4)
    style.paragraph_format.line_spacing = 1.25

header = section.header
hp = header.paragraphs[0]
hp.alignment = WD_ALIGN_PARAGRAPH.LEFT
set_run(hp.add_run("GET ESTIMATES | OFF-PAGE SEO DAILY EXECUTION"), size=8.5, bold=True, color=GREEN)
footer = section.footer
fp = footer.paragraphs[0]
fp.alignment = WD_ALIGN_PARAGRAPH.CENTER
set_run(fp.add_run("Prepared for project management | 31 August 2026 | "), size=8, color=MUTED)
field = OxmlElement("w:fldSimple")
field.set(qn("w:instr"), "PAGE")
fp._p.append(field)

# Cover
add_para(doc, "DAILY EXECUTION + VERIFICATION REPORT", size=9.5, bold=True, color=GREEN, after=18, align=WD_ALIGN_PARAGRAPH.CENTER)
if LOGO.exists():
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(34)
    run = p.add_run()
    run.add_picture(str(LOGO), width=Inches(2.45))
    doc.inline_shapes[-1]._inline.docPr.set("descr", "Get Estimates logo")
add_para(doc, "Off-Page SEO", size=28, bold=True, color=GREEN, after=5, align=WD_ALIGN_PARAGRAPH.CENTER)
add_para(doc, "Daily Work Report", size=28, bold=True, color=GREEN, after=10, align=WD_ALIGN_PARAGRAPH.CENTER)
add_para(doc, "Maximum safe campaign coverage completed today", size=13.5, color=MUTED, after=24, align=WD_ALIGN_PARAGRAPH.CENTER)
add_table(doc, ["Report date", "Campaign stage", "Evidence standard"], [["31 August 2026", "Launch foundation + pre-launch outreach", "Live URL or public source required"]], [2200, 3150, 4010])
add_callout(doc, "Honest completion boundary", "Today covers all research, qualification, prioritization and message preparation that can be verified without contacting third parties. No email, form submission, profile creation or backlink is reported as completed. Publisher responses, live placements and ranking outcomes require future action and verification.", fill=CREAM, accent=GOLD)
add_para(doc, "Prepared for the Get Estimates Project Manager", size=10.5, bold=True, color=GREEN, after=3, align=WD_ALIGN_PARAGRAPH.CENTER)
add_para(doc, "Pakistan Standard Time | Version 1.0", size=9.5, color=MUTED, after=0, align=WD_ALIGN_PARAGRAPH.CENTER)

page_break(doc)
add_para(doc, "01 Executive result", style="Heading 1")
add_para(doc, "Today's objective", style="Heading 2")
add_para(doc, "Start the off-page SEO campaign immediately and compress the maximum useful work from the original three-day launch sprint into one evidence-backed working day.")
add_table(doc, ["Sprint area", "Today", "Result", "Evidence"], [
    ["Day 1 - baseline and targets", "Complete", "Live technical baseline, brand-footprint sample and prospect framework", "HTTP checks, metadata extraction, public search"],
    ["Day 2 - production and partners", "Partial", "25 opportunities qualified; three campaign angles and partner offers drafted", "Direct opportunity pages and public contacts"],
    ["Day 3 - outreach launch", "Ready, not sent", "Five personalized first-wave messages prepared", "Drafts include target, angle, source URL and CTA"],
    ["Backlinks", "Monitoring", "Zero new links claimed", "No live independent placement verified today"],
], [1900, 1350, 3050, 3060])
add_callout(doc, "Management readout", "The campaign is operationally ready for authorized outreach. The fastest next action is to approve the first linkable asset concept and the five A-tier messages, then send them from an owned Get Estimates mailbox. A sent email is outreach, not a backlink; a backlink becomes verified only after the source page is live and checked.")
add_para(doc, "Work completed today", style="Heading 2")
for item in (
    "Verified the live homepage, blog, robots.txt and XML sitemap.",
    "Extracted homepage and blog titles, canonicals and descriptions for pitch destination confidence.",
    "Sampled the current public brand footprint and confirmed the official LinkedIn listing.",
    "Researched and classified 25 media, association, directory, partner and contribution opportunities.",
    "Prepared three asset/pitch angles and five personalized outreach drafts.",
    "Defined verification rules, tracker fields, blockers and the next execution sequence.",
):
    add_bullet(doc, item)

page_break(doc)
add_para(doc, "02 Live baseline verification", style="Heading 1")
add_para(doc, "Production endpoint checks", style="Heading 2")
add_table(doc, ["Endpoint", "HTTP", "Verified result", "Status"], [
    ["https://getestimates.pk/", "200", "Title, canonical and description present", "Verified"],
    ["https://getestimates.pk/blog/", "200", "Dedicated blog metadata present", "Verified"],
    ["https://getestimates.pk/sitemap.xml", "200", "3,065 <loc> entries counted", "Verified"],
    ["https://getestimates.pk/robots.txt", "200", "Allows general crawling; sitemap declared", "Verified"],
], [2700, 900, 3860, 1900])
add_para(doc, "Metadata captured", style="Heading 2")
add_table(doc, ["Route", "Title", "Canonical", "Description summary"], [
    ["Home", "Home Project Cost Estimates Pakistan | Get Estimates", "https://getestimates.pk/", "Project planning, estimate tools, inspiration and fabricator bids"],
    ["Blog", "Home Improvement Cost & Design Guides | Get Estimates", "https://getestimates.pk/blog/", "Pakistan-focused guides for materials, measurements and quotations"],
], [1100, 2950, 2250, 3060], small=True)
add_para(doc, "Brand-footprint sample", style="Heading 2")
add_table(doc, ["Finding", "Evidence", "Interpretation"], [
    ["Official LinkedIn profile found", "https://pk.linkedin.com/company/get-estimates", "Existing branded citation and amplification channel"],
    ["Broad independent mentions not surfaced in sampled queries", "Exact-domain and exact-brand public search", "Authority footprint appears early-stage; not proof of zero links"],
    ["Similar-name international sites exist", "Search results for estimate platforms", "Use Pakistan, construction and brand qualifiers consistently"],
], [2300, 3300, 3760])
add_callout(doc, "Verification limitation", "Public search is a directional sample, not a complete backlink index. Search Console Links and a dedicated backlink database should be used for the authoritative baseline when account/tool access is available.", fill=CREAM, accent=GOLD)

page_break(doc)
add_para(doc, "03 Qualified opportunity database", style="Heading 1")
add_para(doc, "Scoring note", style="Heading 2")
add_para(doc, "Scores below are provisional internal qualification scores based on topical relevance, editorial or partnership fit, public contactability, recency and spam risk. They are not third-party Domain Authority or traffic metrics.")

prospects = [
    ("ADA Magazine", "Media/editorial", "92", "Architecture/design data story", "editor@adapk.com", "https://adapk.com/contact-us/"),
    ("Pakistan Construction & Quarry", "Media/editorial", "91", "Construction-cost data or expert commentary", "marketing@pcq.com.pk", "https://pcq.com.pk/contact/"),
    ("Engineering Post", "Media/editorial", "89", "Engineering/construction technology feature", "info@enggpost.com", "https://enggpost.com/"),
    ("Archi Times / A+I", "Media/editorial", "89", "Architecture planning and material guide", "architimes@gmail.com", "https://architimesonline.com/contact-us/"),
    ("Zameen Blog", "Property media", "88", "Home-project budgeting resource", "blog@zameen.com", "https://www.zameen.com/blog/"),
    ("Graana Blog", "Property media", "86", "PropTech/construction transparency story", "Contact route", "https://www.graana.com/blog/construction/"),
    ("Institute of Architects Pakistan", "Association", "86", "Educational collaboration or expert resource", "info@iap.com.pk", "https://iap.com.pk/iap-contact/"),
    ("ProPakistani", "National media", "84", "ConTech startup or data-led feature", "Contact form", "https://propakistani.pk/contact-us/"),
    ("Profit by Pakistan Today", "Business media", "83", "Construction-market transparency story", "profit@pakistantoday.com.pk", "https://profit.pakistantoday.com.pk/"),
    ("ABAD", "Association", "82", "Builder/homeowner education partnership", "info@abad.com.pk", "https://abad.com.pk/about-abad/"),
    ("Constructors Association of Pakistan", "Association", "82", "Contractor education and cost methodology", "info@cappak.org", "https://cappak.org/"),
    ("PCATP", "Regulatory ecosystem", "80", "Architect verification and homeowner guidance", "Contact route", "https://pcatp.org.pk/registered-firms.php"),
    ("Property & Construction Point", "Contributor", "80", "Original Pakistan construction article", "wali.traders.constructors@gmail.com", "https://propertyandconstructionpoint.com/write-for-us"),
]
add_table(doc, ["Prospect", "Type", "Score", "Best angle", "Contact/evidence"], [[a,b,c,d,f"{e} | {f}"] for a,b,c,d,e,f in prospects], [1900, 1350, 750, 2250, 3110], small=True)

page_break(doc)
add_para(doc, "03 Qualified opportunity database - continued", style="Heading 1")
prospects_2 = [
    ("APFMA", "Supplier association", "79", "Furniture/wardrobe partner guide", "Member directory", "https://apfma.org.pk/members/"),
    ("PASTIC ATI database", "Trade directory", "78", "Association introductions and citation research", "Public database", "https://www.pastic.gov.pk/database-indust-associations.aspx"),
    ("D2C Pakistan", "Industry platform", "78", "Partner listing or co-authored homeowner guide", "Join as Partner", "https://www.d2cpakistan.com/"),
    ("Banjaiga", "Industry platform", "77", "Calculator methodology and provider ecosystem", "Sign-up/contact route", "https://banjaiga.com/mega-database/"),
    ("Home Studio Interiors", "Partner", "76", "Kitchen/wardrobe planning case study", "info@homestudiointeriors.pk", "https://homestudiointeriors.pk/contact/"),
    ("MS Interiors", "Partner", "76", "Interior execution estimate checklist", "hello@msinteriorspk.com", "https://www.msinteriorspk.com/"),
    ("Houseology", "Partner", "74", "Design-build planning collaboration", "Contact form", "https://houseology.pk/contact-us/"),
    ("Inspirations.pk", "Supplier/partner", "74", "Materials or interior inspiration resource", "info@inspirations.pk", "https://inspirations.pk/contact/"),
    ("Home Decor Pakistan", "Retail/partner", "72", "Room-planning and decor sizing guide", "support@homedecorpakistan.com", "https://homedecorpakistan.com/contact"),
    ("Engineering Review via APNS", "Trade media", "72", "Engineering/construction contribution", "info@engineeringreview.com.pk", "https://apns.com.pk/member_publication/index.php"),
    ("Presser Review", "Contributor", "70", "Built-environment community knowledge", "Submission route", "https://presser.pk/submissions/"),
    ("DHA Islamabad-Rawalpindi affiliates", "Partner directory", "70", "Architect/fabricator partnership research", "Public affiliate list", "https://www.dhai-r.com.pk/affiliates/?type=Architects"),
    ("PropertyDeals.pk", "Contributor - hold", "55", "Potential real-estate article; contact is placeholder", "Do not contact until reverified", "https://www.propertydeals.pk/write-for-us/"),
]
add_table(doc, ["Prospect", "Type", "Score", "Best angle", "Contact/evidence"], [[a,b,c,d,f"{e} | {f}"] for a,b,c,d,e,f in prospects_2], [1900, 1350, 750, 2250, 3110], small=True)
add_callout(doc, "Quality control", "PropertyDeals.pk is deliberately on hold because its page labels the displayed editorial email as a placeholder. No submission should be sent until a real editorial contact is independently confirmed. Competitor and directory opportunities should be used for research or genuine collaboration, never forced reciprocal links.", fill=CREAM, accent=GOLD)

page_break(doc)
add_para(doc, "04 Campaign assets and first-wave pitches", style="Heading 1")
add_para(doc, "Asset 1 - recommended priority", style="Heading 2")
add_callout(doc, "Pakistan Home Project Planning Index 2026", "A source-transparent report explaining how homeowners can prepare measurements, material choices, finish level, site photos and quotation questions before requesting an estimate. Include category-level examples for gates, doors, windows, wardrobes, ceilings and room projects; state methodology and limitations; provide one embeddable chart and expert quote.")
add_para(doc, "Two additional promotable assets", style="Heading 2")
for item in (
    "Estimate-Ready Homeowner Checklist: a printable checklist covering measurements, photos, material assumptions, installation and quote comparison.",
    "Pakistan Fabrication Planning Guide: an expert-led resource covering gate, railing, window, wardrobe and ceiling scoping without presenting preliminary estimates as final quotations.",
):
    add_bullet(doc, item)
add_para(doc, "First-wave message 1 - ADA Magazine", style="Heading 2")
add_callout(doc, "Subject: A data-led homeowner planning resource for ADA readers", "Hello ADA Editorial Team,\n\nGet Estimates is preparing a source-transparent Pakistan Home Project Planning Index covering the measurements, material decisions and quotation questions homeowners should resolve before approaching architects or fabricators. The resource is designed as practical education, not a sales page, and can include an original chart plus expert commentary for architecture and design readers.\n\nWould this be relevant for editorial review, an expert contribution or a short data feature? We can share the methodology and draft before publication.\n\nRegards,\nGet Estimates | https://getestimates.pk/")
add_para(doc, "First-wave message 2 - Pakistan Construction & Quarry", style="Heading 2")
add_callout(doc, "Subject: Pakistan homeowner estimate-readiness data for PCQ", "Hello PCQ Team,\n\nGet Estimates is compiling a practical report on the information homeowners and small contractors need before a fabrication or home-improvement estimate can be meaningful: dimensions, materials, finish level, installation scope and site evidence. We can provide a concise chart, methodology notes and an expert comment for a construction-industry story.\n\nMay we send the brief for editorial consideration?\n\nRegards,\nGet Estimates | https://getestimates.pk/")

add_para(doc, "04 First-wave pitches - continued", style="Heading 1")
add_para(doc, "First-wave message 3 - Engineering Post", style="Heading 2")
add_callout(doc, "Subject: ConTech angle - making small-project estimates more transparent", "Hello Engineering Post Team,\n\nGet Estimates is documenting a practical ConTech workflow that helps Pakistani homeowners move from design inspiration to estimate-ready project information before speaking with fabricators. The angle focuses on structured measurements, scope clarity and transparent quotation comparison rather than promotional claims.\n\nWe can provide a short briefing, product screenshots and an expert comment on digitising fragmented small-project estimation. Would this fit an upcoming engineering or technology feature?\n\nRegards,\nGet Estimates | https://getestimates.pk/")
add_para(doc, "First-wave message 4 - Zameen Blog", style="Heading 2")
add_callout(doc, "Subject: Practical guide for homeowners before requesting renovation quotes", "Hello Zameen Blog Team,\n\nWe would like to contribute a practical Pakistan-focused guide explaining what homeowners should prepare before requesting quotes for gates, doors, windows, wardrobes, ceilings or room upgrades. It would cover measurement evidence, finish assumptions, installation scope, quote comparisons and the difference between a preliminary estimate and a final vendor quotation.\n\nThe article would be original, non-promotional and supported by a printable checklist. May we send a proposed outline for review?\n\nRegards,\nGet Estimates | https://getestimates.pk/")
add_para(doc, "First-wave message 5 - Institute of Architects Pakistan", style="Heading 2")
add_callout(doc, "Subject: Homeowner brief-quality resource for possible IAP collaboration", "Hello IAP Secretariat,\n\nGet Estimates is preparing an educational homeowner resource on creating clearer project briefs before engaging architects, contractors and fabricators. It covers dimensions, site photos, functional needs, material preferences, budget assumptions and questions that should remain subject to professional review.\n\nWe would value guidance on whether an architect-reviewed checklist, webinar contribution or public education collaboration would be useful to IAP members and homeowners. No backlink or endorsement is required.\n\nRegards,\nGet Estimates | https://getestimates.pk/")

add_para(doc, "05 Daily verification report", style="Heading 1")
add_table(doc, ["Claim", "Verification method", "Evidence", "Final status"], [
    ["Production endpoints available", "Direct HTTPS request", "Four endpoints returned HTTP 200", "Verified"],
    ["Sitemap is populated", "Counted XML <loc> entries", "3,065 URLs", "Verified"],
    ["Core pitch destinations have metadata", "Raw HTML extraction", "Home and blog titles/canonicals/descriptions", "Verified"],
    ["Official LinkedIn citation exists", "Public search and profile inspection", "pk.linkedin.com/company/get-estimates", "Verified"],
    ["25 prospects researched", "Direct opportunity/contact sources", "25 rows with URL, type, score and angle", "Complete"],
    ["Five personalized messages drafted", "Manual content review", "Target-specific subject, angle and CTA", "Complete"],
    ["Outreach sent", "Sent-mail or form receipt required", "No authorized send performed", "Not started"],
    ["New backlink acquired", "Live publisher page required", "No new live placement", "Monitoring"],
    ["Ranking or traffic improved", "Search Console/GA4 comparison required", "Not measured in today's public audit", "Monitoring"],
], [2400, 2400, 2760, 1800], small=True)
add_para(doc, "Evidence rules for every future daily report", style="Heading 2")
for item in (
    "Research complete: source URL, contact route, opportunity type and qualification decision recorded.",
    "Outreach sent: send timestamp, recipient, subject and message version recorded; delivery failures logged.",
    "Positive reply: reply captured, but not counted as a backlink.",
    "Backlink acquired: publisher URL opens successfully, target URL and placement context are verified, and rel attributes are recorded.",
    "Citation submitted: receipt or public record captured; submission is not marked live until independently checked.",
    "Performance outcome: Search Console and GA4 date ranges and comparison periods recorded.",
):
    add_bullet(doc, item)
add_callout(doc, "No inflated reporting", "Today's report intentionally shows zero sent outreach and zero acquired backlinks. Research and draft production are real completed work; third-party publication and Google outcomes remain separate evidence stages.", fill=CREAM, accent=GOLD)

page_break(doc)
add_para(doc, "06 Next execution sequence", style="Heading 1")
add_para(doc, "Immediate approvals needed", style="Heading 2")
for item in (
    "Approve the Pakistan Home Project Planning Index concept and assign a content/data owner.",
    "Confirm the sender name and authorized Get Estimates mailbox for publisher outreach.",
    "Approve the first five messages or return target-specific edits.",
    "Provide Search Console Links and GA4 organic baseline exports when available.",
):
    add_bullet(doc, item)
add_para(doc, "Next working day", style="Heading 2")
add_table(doc, ["Priority", "Action", "Acceptance evidence"], [
    ["1", "Finalize the first asset outline, methodology and source list", "Approved brief and target URL"],
    ["2", "Reverify five A-tier contacts immediately before sending", "Current contact page and recipient"],
    ["3", "Send the approved five-message wave from the owned mailbox", "Sent timestamps and delivery status"],
    ["4", "Prepare ten additional A/B-tier personalized pitches", "Drafts with one target-specific reference each"],
    ["5", "Open partner conversations with IAP, ABAD and CAP", "Named contact, purpose and next action"],
    ["6", "Publish the daily execution and verification update", "Completed, verified, monitoring and blocked separated"],
], [900, 4700, 3760])
add_para(doc, "Source register", style="Heading 2")
add_para(doc, "Primary live sources reviewed on 31 August 2026 include Get Estimates production pages; LinkedIn; ADA Magazine; Pakistan Construction & Quarry; Engineering Post; Archi Times; Zameen Blog; Graana; IAP; ProPakistani; Profit by Pakistan Today; ABAD; CAP; PCATP; APFMA; PASTIC; D2C Pakistan; Banjaiga; Property & Construction Point; Presser Review; and the listed partner contact pages. URLs are recorded in the opportunity tables.", size=9.2, color=MUTED)
add_callout(doc, "Daily close", "Foundation research is complete, the initial pipeline is prioritized, and the first outreach wave is ready for authorization. Future reports must preserve the same evidence standard: complete only when team-controlled work is finished, verified only with live proof, and monitoring when the outcome depends on a publisher or Google.")

doc.core_properties.title = "Get Estimates - Off-Page SEO Daily Execution Report - 31 August 2026"
doc.core_properties.subject = "Daily off-page SEO work and verification"
doc.core_properties.author = "Get Estimates"
doc.core_properties.keywords = "off-page SEO, backlinks, digital PR, outreach, verification, Get Estimates"
OUT.parent.mkdir(parents=True, exist_ok=True)
doc.save(OUT)
print(OUT)
