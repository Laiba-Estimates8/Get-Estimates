from pathlib import Path

from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "output" / "documents" / "Get-Estimates-14-Day-Off-Page-SEO-Plan.docx"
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
RED = "A63A32"


def rgb(value):
    return RGBColor.from_string(value)


def set_run(run, size=10.5, bold=False, color=INK, italic=False, font="Aptos"):
    run.font.name = font
    fonts = run._element.get_or_add_rPr().rFonts
    fonts.set(qn("w:ascii"), font)
    fonts.set(qn("w:hAnsi"), font)
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic
    run.font.color.rgb = rgb(color)


def shade(cell, fill):
    pr = cell._tc.get_or_add_tcPr()
    node = pr.find(qn("w:shd"))
    if node is None:
        node = OxmlElement("w:shd")
        pr.append(node)
    node.set(qn("w:fill"), fill)


def cell_margins(cell, top=75, start=105, bottom=75, end=105):
    pr = cell._tc.get_or_add_tcPr()
    mar = pr.first_child_found_in("w:tcMar")
    if mar is None:
        mar = OxmlElement("w:tcMar")
        pr.append(mar)
    for name, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = mar.find(qn(f"w:{name}"))
        if node is None:
            node = OxmlElement(f"w:{name}")
            mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def table_borders(table, color=LINE, size=5):
    pr = table._tbl.tblPr
    borders = pr.find(qn("w:tblBorders"))
    if borders is None:
        borders = OxmlElement("w:tblBorders")
        pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        node = borders.find(qn(f"w:{edge}"))
        if node is None:
            node = OxmlElement(f"w:{edge}")
            borders.append(node)
        node.set(qn("w:val"), "single")
        node.set(qn("w:sz"), str(size))
        node.set(qn("w:color"), color)


def repeat_header(row):
    row._tr.get_or_add_trPr().append(OxmlElement("w:tblHeader"))


def prevent_split(row):
    row._tr.get_or_add_trPr().append(OxmlElement("w:cantSplit"))


def set_widths(table, widths):
    table.autofit = False
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    grid = table._tbl.tblGrid
    for child in list(grid):
        grid.remove(child)
    for width in widths:
        col = OxmlElement("w:gridCol")
        col.set(qn("w:w"), str(width))
        grid.append(col)
    for row in table.rows:
        for idx, cell in enumerate(row.cells):
            pr = cell._tc.get_or_add_tcPr()
            tcw = pr.find(qn("w:tcW"))
            if tcw is None:
                tcw = OxmlElement("w:tcW")
                pr.append(tcw)
            tcw.set(qn("w:w"), str(widths[idx]))
            tcw.set(qn("w:type"), "dxa")
            cell_margins(cell)


def add_p(doc, text="", style=None, size=10.5, bold=False, color=INK,
          after=5, align=None, italic=False):
    p = doc.add_paragraph(style=style)
    p.paragraph_format.space_after = Pt(after)
    p.paragraph_format.line_spacing = 1.15
    if align is not None:
        p.alignment = align
    if style == "Heading 1":
        size, bold, color = 17, True, GREEN
        p.paragraph_format.space_before = Pt(3)
        p.paragraph_format.space_after = Pt(8)
        p.paragraph_format.keep_with_next = True
    elif style == "Heading 2":
        size, bold, color = 12.5, True, GREEN_2
        p.paragraph_format.space_before = Pt(7)
        p.paragraph_format.space_after = Pt(4)
        p.paragraph_format.keep_with_next = True
    elif style == "Heading 3":
        size, bold, color = 11, True, GREEN
        p.paragraph_format.space_before = Pt(4)
        p.paragraph_format.space_after = Pt(3)
        p.paragraph_format.keep_with_next = True
    set_run(p.add_run(text), size=size, bold=bold, color=color, italic=italic)
    return p


def add_bullet(doc, text, level=0):
    p = doc.add_paragraph(style="List Bullet" if level == 0 else "List Bullet 2")
    p.paragraph_format.left_indent = Inches(0.34 if level == 0 else 0.62)
    p.paragraph_format.first_line_indent = Inches(-0.17)
    p.paragraph_format.space_after = Pt(3)
    p.paragraph_format.line_spacing = 1.12
    set_run(p.add_run(text), size=10.2)
    return p


def add_callout(doc, title, body, fill=GREEN_LIGHT, accent=GREEN_2):
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Inches(0.08)
    p.paragraph_format.right_indent = Inches(0.08)
    p.paragraph_format.space_before = Pt(3)
    p.paragraph_format.space_after = Pt(8)
    p.paragraph_format.line_spacing = 1.14
    ppr = p._p.get_or_add_pPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), fill)
    ppr.append(shd)
    borders = OxmlElement("w:pBdr")
    left = OxmlElement("w:left")
    left.set(qn("w:val"), "single")
    left.set(qn("w:sz"), "24")
    left.set(qn("w:space"), "8")
    left.set(qn("w:color"), accent)
    borders.append(left)
    ppr.append(borders)
    set_run(p.add_run(title), size=10.8, bold=True, color=GREEN)
    p.add_run().add_break()
    set_run(p.add_run(body), size=9.8, color=INK)


def add_table(doc, headers, rows, widths, font_size=8.2, first_col_bold=True):
    table = doc.add_table(rows=1, cols=len(headers))
    table_borders(table)
    repeat_header(table.rows[0])
    prevent_split(table.rows[0])
    for idx, label in enumerate(headers):
        cell = table.rows[0].cells[idx]
        shade(cell, GREEN)
        cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
        p = cell.paragraphs[0]
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.line_spacing = 1.0
        set_run(p.add_run(label), size=font_size, bold=True, color=WHITE)
    for ridx, row_data in enumerate(rows):
        cells = table.add_row().cells
        prevent_split(table.rows[-1])
        for idx, value in enumerate(row_data):
            cell = cells[idx]
            if ridx % 2:
                shade(cell, CREAM)
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.04
            set_run(p.add_run(str(value)), size=font_size - 0.25,
                    bold=first_col_bold and idx == 0,
                    color=GREEN if first_col_bold and idx == 0 else INK)
    set_widths(table, widths)
    add_p(doc, "", size=2, after=1)
    return table


def page_title(doc, number, title, subtitle=None):
    if number != "01":
        doc.add_page_break()
    p = add_p(doc, f"{number}  {title}", style="Heading 1")
    if subtitle:
        add_p(doc, subtitle, size=9.4, color=MUTED, italic=True, after=8)
    return p


def add_page_field(paragraph):
    field = OxmlElement("w:fldSimple")
    field.set(qn("w:instr"), "PAGE")
    paragraph._p.append(field)


def add_logo_alt(inline_shape, descr):
    doc_pr = inline_shape._inline.docPr
    doc_pr.set("descr", descr)
    doc_pr.set("title", "Get Estimates")


doc = Document()
sec = doc.sections[0]
sec.top_margin = Inches(0.72)
sec.bottom_margin = Inches(0.66)
sec.left_margin = Inches(0.78)
sec.right_margin = Inches(0.78)
sec.header_distance = Inches(0.28)
sec.footer_distance = Inches(0.3)

styles = doc.styles
styles["Normal"].font.name = "Aptos"
styles["Normal"].font.size = Pt(10.5)
for style_name in ("Heading 1", "Heading 2", "Heading 3"):
    styles[style_name].font.name = "Aptos Display"

# Customer-pack header and compact footer.
header = sec.header
ht = header.add_table(rows=1, cols=2, width=Inches(7.0))
ht.alignment = WD_TABLE_ALIGNMENT.CENTER
repeat_header(ht.rows[0])
set_widths(ht, [4600, 5400])
left, right = ht.rows[0].cells
left_p = left.paragraphs[0]
if LOGO.exists():
    shape = left_p.add_run().add_picture(str(LOGO), width=Inches(0.78))
    add_logo_alt(shape, "Get Estimates logo")
right_p = right.paragraphs[0]
right_p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
set_run(right_p.add_run("OFF-PAGE SEO  |  EXECUTION PLAN"), size=8, bold=True, color=GREEN)
table_borders(ht, color=WHITE, size=0)

footer = sec.footer
fp = footer.paragraphs[0]
fp.alignment = WD_ALIGN_PARAGRAPH.CENTER
set_run(fp.add_run("Get Estimates  •  14-Day Controlled Execution  •  Page "), size=8, color=MUTED)
add_page_field(fp)

# PAGE 1 — Cover and decision.
page_title(doc, "01", "14-Day Off-Page SEO Execution Plan")
add_p(doc, "Minimum realistic operational schedule", size=14, bold=True, color=GOLD, after=3)
add_p(doc, "Campaign window: 1–14 September 2026  |  10 working days / 14 calendar days", size=10.2, color=MUTED, after=15)
add_callout(
    doc,
    "MANAGEMENT DECISION",
    "Get Estimates ka team-controlled off-page SEO execution 14 calendar days mein close kiya ja sakta hai. Is duration mein research, assets, prospecting, outreach preparation/authorized sending, follow-ups, verification aur final reporting cover honge. Third-party approvals, backlinks, Google rankings aur traffic outcomes external hain; inhein final day par Monitoring mein hand off kiya jayega.",
    fill=CREAM,
    accent=GOLD,
)
add_p(doc, "Success ka matlab", style="Heading 2")
add_bullet(doc, "Har activity evidence ke saath tracker mein record ho: URL, contact, action, date, owner, status aur proof.")
add_bullet(doc, "Sirf relevant, editorial aur policy-safe opportunities use hon; paid/spam link schemes reject hon.")
add_bullet(doc, "External action sirf approved account access aur authorization ke baad ki jaye.")
add_bullet(doc, "Day 14 par execution close, results verified, blockers disclosed aur 30-day monitoring handoff ready ho.")
add_p(doc, "Final closure states", style="Heading 2")
add_table(doc, ["State", "Meaning"], [
    ("Complete", "Team-controlled task finished and proof attached."),
    ("Verified", "Public URL, platform receipt, response or analytics evidence checked."),
    ("Monitoring", "Action complete; external response, indexing, referral or ranking outcome pending."),
    ("Blocked", "Credential, approval, contact data or platform access is missing; owner and next action recorded."),
], [1900, 7600], font_size=8.8)
add_p(doc, "Prepared for: Project Manager  |  Website: getestimates.pk  |  Version: 1 September 2026", size=8.8, color=MUTED, italic=True, after=0)

# PAGE 2 — Baseline.
page_title(doc, "02", "Starting Position & Scope Control", "Existing campaign status is preserved; the compressed plan does not rewrite prior evidence.")
add_p(doc, "Recorded baseline", style="Heading 2")
add_table(doc, ["Existing item", "Current state", "Treatment in this plan"], [
    ("Original Plan Day 1", "Complete", "Retain its evidence; do not repeat completed work."),
    ("Original Plan Day 2", "Complete", "Retain its evidence; use outputs as campaign inputs."),
    ("Original Plan Day 3", "Permanently Blocked / Skipped", "Do not falsely mark complete; record the reason and approved substitute, if any."),
    ("Original Plan Day 4", "Monitoring / Blocked", "Close only when authenticated Search Console/GA4 evidence is available."),
    ("Original Plan Day 5", "Complete", "Retain evidence and continue from the next untouched work."),
], [2200, 2350, 4950], font_size=8.25)
add_callout(doc, "IMPORTANT LABEL RULE", "Naya calendar schedule ‘Compressed Day 1–14’ ke naam se chalega. Is ka Compressed Day 3, purane Original Plan Day 3 ka replacement ya false completion nahi hai.")
add_p(doc, "Included", style="Heading 2")
add_bullet(doc, "Competitor/link-gap research, prospect qualification, linkable resources, citations, mention reclamation, digital PR and partner outreach.")
add_bullet(doc, "Outreach personalization, approved sending, follow-up cadence, public placement checks and referral/visibility monitoring.")
add_bullet(doc, "Daily Roman Urdu status report, dated evidence register, weekly management summaries and final verification report.")
add_p(doc, "Excluded from a completion guarantee", style="Heading 2")
add_bullet(doc, "Guaranteed backlink quantity, domain authority increase, Google ranking position, traffic, leads or publisher response time.")
add_bullet(doc, "Buying links, private blog networks, automated mass submissions, fake reviews, irrelevant directories or hidden sponsorships.")

# PAGE 3 — Targets and evidence.
page_title(doc, "03", "Targets, KPIs & Evidence Standard")
add_p(doc, "14-day controllable delivery targets", style="Heading 2")
add_table(doc, ["Workstream", "Target by Day 14", "Proof required"], [
    ("Qualified prospects", "60–80 scored opportunities", "Prospect sheet with URL, fit, authority/relevance notes, contact and status."),
    ("Personalized outreach", "40–60 messages prepared; sent only if authorized", "Final copy plus sent receipt/message ID when actually sent."),
    ("Follow-ups", "20–40 where a first message was delivered", "Original delivery evidence, due date and follow-up receipt."),
    ("Linkable resources", "2 live or publish-ready resources", "Canonical URL or approved final draft, owner and publishing status."),
    ("Citations / reclamation", "8–12 verified checks/actions", "Public profile/mention URL, before/after status and evidence."),
    ("Partnership conversations", "4–8 opened, not guaranteed", "Delivery/response evidence and next owner."),
    ("Reporting", "Daily log + 2 weekly summaries + final report", "Dated DOCX/report links and tracker snapshot."),
], [2000, 2850, 4650], font_size=7.95)
add_p(doc, "External outcome indicators — targets, not promises", style="Heading 2")
add_table(doc, ["Indicator", "Directional target", "How to report"], [
    ("New relevant referring domains", "2–5", "Count only publicly accessible, relevant and independently verified links."),
    ("Public mentions / coverage", "3–8", "Separate linked from unlinked mentions; preserve live URLs."),
    ("Positive response rate", "8–15%", "Responses ÷ delivered outreach; exclude drafts and bounces."),
    ("Referral / search movement", "Directional", "Report GA4/GSC observations with dates; do not attribute causation without evidence."),
], [2350, 2150, 5000], font_size=8.2)
add_callout(doc, "NO-EVIDENCE RULE", "Draft ≠ sent, submission ≠ acceptance, accepted ≠ live, live ≠ indexed, and indexed ≠ ranking improvement. Har stage alag record hogi.", fill=CREAM, accent=GOLD)

# PAGE 4 — Days 1-4.
page_title(doc, "04", "Daily Schedule — Compressed Days 1–4", "Tuesday 1 September to Friday 4 September 2026")
add_table(doc, ["Day / date", "Primary work", "End-of-day deliverable", "Gate / evidence"], [
    ("Day 1\nTue 01 Sep", "Campaign reset: consolidate prior evidence, freeze baseline, define target pages, audiences and exclusions; create access/approval register.", "Approved campaign brief, tracker, evidence folders and responsibility matrix.", "Existing Days 1/2/5 remain complete; Original Day 3 remains skipped; Original Day 4 remains monitoring."),
    ("Day 2\nWed 02 Sep", "Prospect Wave A: research and score 30–40 editorial, resource, trade, home-design, construction and Pakistan-local opportunities.", "Qualified Wave A list with page-level angle and contact path.", "Every row must include live URL, relevance note, contact and duplicate check."),
    ("Day 3\nThu 03 Sep", "Asset sprint: finish resource #2 or produce a publish-ready expert guide/checklist; map anchor-safe landing pages and outreach angles.", "One live or publish-ready asset package plus canonical/ownership plan.", "No thin, copied or AI-only generic asset; editorial review recorded."),
    ("Day 4\nFri 04 Sep", "Public mention, citation and backlink audit; identify inaccurate profiles, unlinked mentions, broken destinations and reclamation opportunities.", "8–12 checked records and a prioritized correction/reclamation queue.", "Use public evidence only; external edits/submissions require approval/access."),
], [1250, 3650, 2850, 1750], font_size=7.35)
add_p(doc, "Daily completion rule", style="Heading 2")
add_bullet(doc, "Day closes only when its deliverable exists and evidence is attached; otherwise use Partial or Blocked with reason.")
add_bullet(doc, "Weekend work is research, QA and preparation-first; outbound actions follow recipient suitability and authorization.")

# PAGE 5 — Days 5-8.
page_title(doc, "05", "Daily Schedule — Compressed Days 5–8", "Saturday 5 September to Tuesday 8 September 2026")
add_table(doc, ["Day / date", "Primary work", "End-of-day deliverable", "Gate / evidence"], [
    ("Day 5\nSat 05 Sep", "Personalize Wave A messages; match each opportunity to one useful asset, specific page and non-spam editorial reason.", "20–30 sender-ready emails/messages, subject variants and QA checklist.", "Prepared status only unless actual sender authorization and account access exist."),
    ("Day 6\nSun 06 Sep", "Execute authorized Wave A outreach; where sending is unavailable, finish sender queues and precise manual instructions.", "Delivery register or complete approved send pack; bounces separated.", "A message counts as sent only with receipt, timestamp or platform message ID."),
    ("Day 7\nMon 07 Sep", "Expand prospect list, distribution routes and citation actions; review early replies and assign next actions.", "Wave B shortlist, response log and updated action owners.", "Follow-up only when agreed cadence is due; do not send premature reminders."),
    ("Day 8\nTue 08 Sep", "Prospect Wave B and partnership angles: designers, architects, contractors, material brands, associations and relevant publishers.", "20–30 additional qualified prospects and 15–20 personalized messages.", "Partnership value proposition must be mutual, specific and non-transactional."),
], [1250, 3650, 2850, 1750], font_size=7.35)
add_p(doc, "Required controls", style="Heading 2")
add_bullet(doc, "Use a named sender, business mailbox, approved signature, consistent brand description and functioning destination URLs.")
add_bullet(doc, "Avoid identical bulk copy; personalization must reference the actual site/page and explain user value.")

# PAGE 6 — Days 9-12.
page_title(doc, "06", "Daily Schedule — Compressed Days 9–12", "Wednesday 9 September to Saturday 12 September 2026")
add_table(doc, ["Day / date", "Primary work", "End-of-day deliverable", "Gate / evidence"], [
    ("Day 9\nWed 09 Sep", "Citation/reclamation execution: correct approved business profiles; request link fixes or attribution for qualified mentions.", "Action log with public URLs, before/after status and pending approvals.", "No directory created solely for a link; business identity must stay accurate and consistent."),
    ("Day 10\nThu 10 Sep", "Digital PR/resource/broken-link wave: pitch genuinely useful replacements, expert contributions or data-led angles.", "Authorized sends or ready-to-send queue; opportunity-level proof.", "No fabricated statistics, fake expertise, paid editorial disguise or keyword-stuffed anchors."),
    ("Day 11\nFri 11 Sep", "Monitor public links, mentions, responses and referral signals; assess quality, indexability, relevance and destination health.", "Verified placement register and issue/escalation list.", "A placement counts only after opening the public URL and confirming destination and attribution."),
    ("Day 12\nSat 12 Sep", "Reconcile campaign tracker, prepare due follow-ups, close duplicates, calculate delivery/response metrics and draft final dashboard.", "Clean tracker, final follow-up queue and management dashboard draft.", "Metrics use delivered messages only; unresolved evidence is labelled unknown, not assumed."),
], [1250, 3650, 2850, 1750], font_size=7.35)
add_callout(doc, "QUALITY GATE", "Relevance aur editorial legitimacy volume se zyada important hain. Low-quality link milne par target count ko protect karne ke liye usay accept na karein.")

# PAGE 7 — Days 13-14 and closure.
page_title(doc, "07", "Daily Schedule — Compressed Days 13–14", "Sunday 13 September to Monday 14 September 2026")
add_table(doc, ["Day / date", "Primary work", "End-of-day deliverable", "Gate / evidence"], [
    ("Day 13\nSun 13 Sep", "Final due follow-ups: one concise value-led reminder for delivered Wave A/Wave B messages where cadence permits; close silent sequences.", "Follow-up receipts, closed/no-response rows and owner for every live conversation.", "Maximum sensible sequence; no harassment, repeated daily chasing or unauthorized sends."),
    ("Day 14\nMon 14 Sep", "Final verification: open every claimed placement, reconcile all receipts and responses, calculate KPIs, record blockers and create management closeout.", "Final verification report, evidence index, results dashboard and 30-day monitoring handoff.", "No unsupported completion claim; external outcomes remain Monitoring with review dates."),
], [1250, 3650, 2850, 1750], font_size=7.8)
add_p(doc, "Day 14 acceptance checklist", style="Heading 2")
add_bullet(doc, "60–80 qualified prospects are deduplicated and scored, or any shortfall is explained with evidence.")
add_bullet(doc, "40–60 personalized messages are prepared; sent totals include delivery proof only.")
add_bullet(doc, "Follow-ups are tied to real first-touch evidence and proper timing.")
add_bullet(doc, "Two linkable resources are live or publish-ready with clear owner/status.")
add_bullet(doc, "All claimed mentions/backlinks have been opened and classified by relevance, link type, destination and live status.")
add_bullet(doc, "Original Plan Day 3 is still shown as skipped; Original Plan Day 4 is closed only with authenticated evidence.")
add_bullet(doc, "Final report clearly separates Complete, Verified, Monitoring and Blocked.")
add_callout(doc, "CLOSEOUT POSITION", "14 din ke baad operational sprint complete ho sakta hai. Backlink acquisition, publisher response, indexing, rankings aur traffic ko 30-day monitoring cycle mein continue karna professional aur evidence-correct closure hai.", fill=CREAM, accent=GOLD)

# PAGE 8 — Access and governance.
page_title(doc, "08", "Access, Approvals & Risk Controls")
add_p(doc, "Minimum access needed", style="Heading 2")
add_table(doc, ["Access / input", "Why needed", "If missing"], [
    ("Approved business email/sender identity", "Outreach delivery and trustworthy replies.", "Messages remain Prepared; provide manual send pack."),
    ("Search Console read access", "Links, indexing and search performance evidence.", "Keep Original Day 4 / GSC metrics in Monitoring."),
    ("GA4 read access", "Referral sessions, engagement and conversions.", "Report public/receipt evidence only; GA4 outcome unverified."),
    ("Official business details", "Citation consistency: name, URL, phone, address/service area.", "Do not create or change profiles until approved."),
    ("Publisher/profile account access", "Authorized submission or correction.", "Record exact manual steps and screenshot requirement."),
    ("Approval for assets and claims", "Prevents inaccurate or unapproved public messaging.", "Keep asset/pitch as Draft or Ready for Approval."),
], [2450, 3550, 3500], font_size=8.05)
add_p(doc, "Stop conditions", style="Heading 2")
add_bullet(doc, "Opportunity requests payment for followed links without clear sponsorship disclosure.")
add_bullet(doc, "Site is irrelevant, deindexed-looking, auto-generated, unsafe, or has obvious link-farm patterns.")
add_bullet(doc, "Contact asks for credentials, sensitive customer data or access outside approved scope.")
add_bullet(doc, "Claim cannot be supported, destination is broken, or brand/business details conflict.")
add_p(doc, "Escalation format", style="Heading 2")
add_callout(doc, "BLOCKER RECORD", "Date • affected task • exact missing item • evidence checked • risk • responsible owner • manual step required • due date • current status.")

# PAGE 9 — Reporting and handoff.
page_title(doc, "09", "Daily Reporting, Verification & Monitoring Handoff")
add_p(doc, "Daily 8:30 AM run", style="Heading 2")
add_table(doc, ["Report section", "Required content"], [
    ("Aaj ka scope", "Compressed day/date, objective and workstream."),
    ("Kiya gaya kaam", "Exact completed actions; drafts, sends and live outcomes separated."),
    ("Evidence", "Public URLs, receipts, message IDs, screenshots/files and tracker rows."),
    ("Results", "Counts for researched, qualified, prepared, sent, delivered, replied and live."),
    ("Blocked / monitoring", "Reason, owner, next action and review date."),
    ("Kal ka task", "Next compressed day, dependencies and expected deliverable."),
], [2500, 7000], font_size=8.4)
add_p(doc, "Reporting cadence", style="Heading 2")
add_table(doc, ["When", "Output"], [
    ("Every day", "Roman Urdu user summary plus dated professional DOCX evidence report."),
    ("End of Day 7", "Week 1 management checkpoint: outputs, response data, risks and reallocation."),
    ("End of Day 14", "Final verification report, evidence index, KPI dashboard and monitoring handoff."),
    ("Post-sprint Days 21 / 30 / 45", "Monitor publisher responses, live links, referral traffic, GSC links/indexing and ranking direction."),
], [2500, 7000], font_size=8.4)
add_p(doc, "Final manager summary format", style="Heading 2")
add_bullet(doc, "Operational completion percentage based only on controllable deliverables.")
add_bullet(doc, "Verified outcomes: live backlinks, mentions, replies, referral signals and authenticated GSC/GA4 observations.")
add_bullet(doc, "Open outcomes: publisher decisions, indexing, rankings, traffic and leads with next review dates.")
add_bullet(doc, "Risk and compliance confirmation: no manipulative link tactics, fabricated evidence or unsupported claims.")
add_callout(doc, "FINAL RECOMMENDATION", "Is sprint ko 1 September 2026 se start karke 14 September 2026 ko operationally close karein. Daily evidence-based reporting chale, aur 15 September se outcomes ko monitoring lifecycle mein shift kar diya jaye.", fill=CREAM, accent=GOLD)

# Document metadata and save.
props = doc.core_properties
props.title = "Get Estimates — 14-Day Off-Page SEO Execution Plan"
props.subject = "Compressed evidence-based off-page SEO implementation plan"
props.author = "Get Estimates"
props.keywords = "Get Estimates, off-page SEO, outreach, backlinks, digital PR, verification"
props.comments = "Manager-ready execution plan; external SEO outcomes are not guaranteed."

OUT.parent.mkdir(parents=True, exist_ok=True)
doc.save(OUT)
print(OUT)
