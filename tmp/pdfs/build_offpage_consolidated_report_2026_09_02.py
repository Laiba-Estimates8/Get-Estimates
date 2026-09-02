from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfbase import pdfmetrics
from reportlab.platypus import (
    Flowable,
    KeepTogether,
    PageBreak,
    Paragraph,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle,
)


ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "output" / "pdf" / "Get-Estimates-Off-Page-SEO-Complete-Progress-Report-2026-09-02.pdf"
OUT.parent.mkdir(parents=True, exist_ok=True)

GREEN = colors.HexColor("#0E5A45")
DARK = colors.HexColor("#17352D")
MINT = colors.HexColor("#DDF1EA")
LIME = colors.HexColor("#B9E778")
PALE = colors.HexColor("#F4F8F6")
INK = colors.HexColor("#1E2D29")
MUTED = colors.HexColor("#60716B")
AMBER = colors.HexColor("#E3A930")
AMBER_BG = colors.HexColor("#FFF5D9")
RED = colors.HexColor("#B8413E")
RED_BG = colors.HexColor("#FDE8E7")
BLUE = colors.HexColor("#3E6B8C")
BLUE_BG = colors.HexColor("#E8F1F7")
LINE = colors.HexColor("#D3DFDA")
WHITE = colors.white


def register_font():
    candidates = [
        Path(r"C:\Windows\Fonts\arial.ttf"),
        Path(r"C:\Windows\Fonts\segoeui.ttf"),
    ]
    for p in candidates:
        if p.exists():
            pdfmetrics.registerFont(TTFont("ReportFont", str(p)))
            return "ReportFont"
    return "Helvetica"


FONT = register_font()
styles = getSampleStyleSheet()

TITLE = ParagraphStyle(
    "Title", parent=styles["Title"], fontName=FONT, fontSize=25, leading=31,
    textColor=DARK, alignment=TA_LEFT, spaceAfter=7 * mm,
)
SUBTITLE = ParagraphStyle(
    "Subtitle", parent=styles["Normal"], fontName=FONT, fontSize=10.5,
    leading=15, textColor=MUTED, spaceAfter=5 * mm,
)
H1 = ParagraphStyle(
    "H1", parent=styles["Heading1"], fontName=FONT, fontSize=17, leading=21,
    textColor=DARK, spaceBefore=2 * mm, spaceAfter=4 * mm,
)
H2 = ParagraphStyle(
    "H2", parent=styles["Heading2"], fontName=FONT, fontSize=12.2, leading=16,
    textColor=GREEN, spaceBefore=3 * mm, spaceAfter=2.5 * mm,
)
BODY = ParagraphStyle(
    "Body", parent=styles["BodyText"], fontName=FONT, fontSize=8.6, leading=12.4,
    textColor=INK, spaceAfter=2.1 * mm,
)
SMALL = ParagraphStyle(
    "Small", parent=BODY, fontSize=7.4, leading=10.2, textColor=MUTED,
)
WHITE_TEXT = ParagraphStyle(
    "White", parent=BODY, fontSize=8.5, leading=12, textColor=WHITE,
)
CALLOUT = ParagraphStyle(
    "Callout", parent=BODY, fontSize=9, leading=13, textColor=DARK,
)
TABLE_HEAD = ParagraphStyle(
    "TableHead", parent=SMALL, fontSize=7.1, leading=9.1, textColor=WHITE,
)
TABLE_TEXT = ParagraphStyle(
    "TableText", parent=SMALL, fontSize=6.9, leading=9.3, textColor=INK,
)


def P(text, style=BODY):
    return Paragraph(text, style)


def bullet(text):
    return Paragraph(f"<font color='#0E5A45'>-</font> {text}", BODY)


class ProgressBar(Flowable):
    def __init__(self, complete, total, width=168 * mm, height=15 * mm):
        super().__init__()
        self.complete = complete
        self.total = total
        self.width = width
        self.height = height

    def draw(self):
        ratio = self.complete / self.total
        c = self.canv
        c.setFillColor(colors.HexColor("#E5ECE9"))
        c.roundRect(0, 0, self.width, self.height, 4 * mm, stroke=0, fill=1)
        c.setFillColor(GREEN)
        c.roundRect(0, 0, self.width * ratio, self.height, 4 * mm, stroke=0, fill=1)
        c.setFillColor(WHITE)
        c.setFont(FONT, 9)
        c.drawString(5 * mm, 5 * mm, f"{self.complete} of {self.total} compressed days complete")
        c.setFillColor(DARK)
        c.drawRightString(self.width - 5 * mm, 5 * mm, f"{ratio * 100:.1f}%")


class FunnelChart(Flowable):
    def __init__(self, data, width=168 * mm, row_h=11 * mm):
        super().__init__()
        self.data = data
        self.width = width
        self.row_h = row_h
        self.height = row_h * len(data)

    def draw(self):
        c = self.canv
        max_value = max(v for _, v, _ in self.data) or 1
        label_w = 48 * mm
        bar_w = self.width - label_w - 14 * mm
        for idx, (label, value, color) in enumerate(self.data):
            y = self.height - (idx + 1) * self.row_h + 2.5 * mm
            c.setFont(FONT, 7.5)
            c.setFillColor(INK)
            c.drawString(0, y + 1.2 * mm, label)
            c.setFillColor(colors.HexColor("#E8EEEB"))
            c.roundRect(label_w, y, bar_w, 5.5 * mm, 2.4 * mm, stroke=0, fill=1)
            if value:
                c.setFillColor(color)
                c.roundRect(label_w, y, bar_w * value / max_value, 5.5 * mm, 2.4 * mm, stroke=0, fill=1)
            c.setFillColor(DARK)
            c.drawRightString(self.width, y + 1.2 * mm, str(value))


def callout(title, text, fill=MINT, accent=GREEN):
    data = [[P(f"<b>{title}</b><br/>{text}", CALLOUT)]]
    table = Table(data, colWidths=[168 * mm])
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), fill),
        ("BOX", (0, 0), (-1, -1), 0.5, accent),
        ("LINEBEFORE", (0, 0), (0, -1), 4, accent),
        ("LEFTPADDING", (0, 0), (-1, -1), 5 * mm),
        ("RIGHTPADDING", (0, 0), (-1, -1), 5 * mm),
        ("TOPPADDING", (0, 0), (-1, -1), 4 * mm),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4 * mm),
    ]))
    return table


def metric_cards(items):
    cells = []
    for value, label, fill in items:
        cells.append(P(f"<font size='16'><b>{value}</b></font><br/><font size='7'>{label}</font>", ParagraphStyle(
            "metric", parent=BODY, alignment=TA_CENTER, textColor=DARK, leading=15,
        )))
    table = Table([cells], colWidths=[168 * mm / len(items)], rowHeights=[23 * mm])
    commands = [
        ("BOX", (0, 0), (-1, -1), 0.5, LINE),
        ("INNERGRID", (0, 0), (-1, -1), 0.5, LINE),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("LEFTPADDING", (0, 0), (-1, -1), 2 * mm),
        ("RIGHTPADDING", (0, 0), (-1, -1), 2 * mm),
    ]
    for i, (_, _, fill) in enumerate(items):
        commands.append(("BACKGROUND", (i, 0), (i, 0), fill))
    table.setStyle(TableStyle(commands))
    return table


def data_table(headers, rows, widths, font_size=6.9, repeat=1):
    head = [P(f"<b>{h}</b>", TABLE_HEAD) for h in headers]
    body = [[P(str(cell), ParagraphStyle("cell", parent=TABLE_TEXT, fontSize=font_size, leading=font_size + 2.2)) for cell in row] for row in rows]
    table = Table([head] + body, colWidths=widths, repeatRows=repeat, hAlign="LEFT")
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), GREEN),
        ("TEXTCOLOR", (0, 0), (-1, 0), WHITE),
        ("GRID", (0, 0), (-1, -1), 0.35, LINE),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 2.1 * mm),
        ("RIGHTPADDING", (0, 0), (-1, -1), 2.1 * mm),
        ("TOPPADDING", (0, 0), (-1, -1), 1.8 * mm),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 1.8 * mm),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [WHITE, PALE]),
    ]))
    return table


def page_header_footer(canvas, doc):
    canvas.saveState()
    width, height = A4
    canvas.setFillColor(GREEN)
    canvas.rect(0, height - 10 * mm, width, 10 * mm, stroke=0, fill=1)
    canvas.setFillColor(WHITE)
    canvas.setFont(FONT, 7.5)
    canvas.drawString(20 * mm, height - 6.4 * mm, "GET ESTIMATES | OFF-PAGE SEO CONTROL REPORT")
    canvas.setFillColor(MUTED)
    canvas.setFont(FONT, 7)
    canvas.drawString(20 * mm, 9 * mm, "Evidence snapshot: 2 September 2026 | Pakistan Standard Time")
    canvas.drawRightString(width - 20 * mm, 9 * mm, f"Page {doc.page}")
    canvas.restoreState()


story = []

# Page 1 - Cover
story += [Spacer(1, 15 * mm), P("GET ESTIMATES", ParagraphStyle("brand", parent=H2, fontSize=12, textColor=GREEN)),
          P("Complete Off-Page SEO<br/>Progress & Verification Report", TITLE),
          P("Project-manager edition | Current campaign evidence, blocked work, undone items and completion plan", SUBTITLE),
          Spacer(1, 4 * mm), ProgressBar(8, 14), Spacer(1, 8 * mm),
          metric_cards([
              ("36", "Qualified prospects", MINT),
              ("20", "Tailored messages", colors.HexColor("#EAF5D9")),
              ("21", "Email send attempts", BLUE_BG),
              ("17", "Prospects with no failure notice", PALE),
          ]), Spacer(1, 7 * mm),
          callout("EXECUTIVE OUTCOME",
                  "Compressed Days 1-8 are complete at the team-controlled level. Day 9 route readiness is prepared but remains open because Zameen needs an approved phone number, WhatsApp Web needs QR login for Faisal Raza, and ODBP's interactive form is blocked by its browser security check. Six campaign days remain: Days 9-14."),
          Spacer(1, 6 * mm),
          callout("OUTCOME BOUNDARY",
                  "There are 4 address-level delivery failures, 1 automated receipt acknowledgment, 0 human/editorial acceptances, 0 verified placements and 0 verified backlinks. Email sent is not backlink acquired.", fill=AMBER_BG, accent=AMBER),
          Spacer(1, 8 * mm),
          P("Prepared for: Project Manager<br/>Website: https://getestimates.pk/<br/>Report date: 2 September 2026<br/>Campaign window: 1-14 September 2026", SUBTITLE),
          PageBreak()]

# Page 2 - Dashboard
story += [P("1. Current Campaign Dashboard", H1),
          P("The graph shows verified work stages, not projected outcomes. The conversion from outreach to backlinks is currently zero because publisher decisions and live placements have not occurred.", BODY),
          FunnelChart([
              ("Qualified prospects", 36, GREEN),
              ("Tailored messages", 20, colors.HexColor("#77A93B")),
              ("Unique prospects attempted", 18, BLUE),
              ("No-failure-notice prospects", 17, colors.HexColor("#5B9B72")),
              ("Human/editorial replies", 0, AMBER),
              ("Verified backlinks", 0, RED),
          ]), Spacer(1, 5 * mm),
          data_table(["Metric", "Verified result", "Interpretation"], [
              ("Campaign schedule", "8 of 14 complete (57.1%)", "Days 9-14 remain; Day 9 readiness work exists but is not closed."),
              ("Prospect pipeline", "36 qualified", "Day 14 target is 60-80; gap is 24-44 qualified prospects."),
              ("Personalization", "20 sender-ready messages", "Day 14 target is 40-60; gap is 20-40 messages."),
              ("Email execution", "21 attempts across 18 unique prospects", "Includes corrected-address retries; it is not 21 unique prospects."),
              ("Delivery exceptions", "4 address failures", "Original CAP, ASDS, Pakistan GBC addresses plus Zameen blog address."),
              ("Response evidence", "1 automated acknowledgment", "Dawn Prism receipt only; decision checkpoint is 9 September 2026."),
              ("Authority outcome", "0 verified backlinks", "No public publisher URL has yet been verified with target and link context."),
          ], [40 * mm, 44 * mm, 84 * mm], font_size=7.3),
          Spacer(1, 5 * mm),
          callout("CONTROLLED COMPLETION",
                  "Research, asset preparation, personalization, authorized sending, bounce handling and route verification count as controlled work. Rankings, traffic, publisher acceptance and backlinks remain external outcomes and cannot be marked complete without direct evidence.", fill=BLUE_BG, accent=BLUE),
          PageBreak()]

# Page 3 - Status method
story += [P("2. Scope, Status and Evidence Rules", H1),
          P("This report uses the current Compressed Day 1-14 campaign. Older 30-day and original-plan labels are retained only as historical context and are not added to the current completion count.", BODY),
          H2 and P("Status vocabulary", H2),
          data_table(["Status", "Meaning", "Required proof"], [
              ("Complete", "Team-controlled deliverable exists and was checked.", "Dated file, tracker row, rendered page, send receipt or equivalent evidence."),
              ("Verified", "The claimed property was directly checked.", "Live URL, Gmail Sent subject, bounce notice, rendered metadata or public record."),
              ("Monitoring", "Controlled action is done; external outcome is pending.", "Next review date and evidence owner."),
              ("Blocked", "A required credential, approval, field or external system prevents closure.", "Exact blocker, affected task, owner and safe next step."),
              ("Undone", "Scheduled work has not yet been executed.", "Remaining-day plan and acceptance criteria."),
          ], [27 * mm, 68 * mm, 73 * mm], font_size=7.5),
          Spacer(1, 5 * mm),
          P("Evidence rules", H2),
          bullet("Draft is not sent. A message is sent only when a Gmail Sent subject, receipt, timestamp or platform ID exists."),
          bullet("No bounce notice is not proof that a human read the message; it only means no delivery failure was observed at the checkpoint."),
          bullet("Automated acknowledgment is separated from a human/editorial reply."),
          bullet("Accepted is not live. Live is not indexed. Indexed is not ranking improvement."),
          bullet("A backlink counts only after the public publisher URL opens and the destination, context and link attributes are checked."),
          bullet("Paid followed links, PBNs, automated mass submissions, fake reviews and irrelevant directories are excluded."),
          Spacer(1, 5 * mm),
          callout("AUDIT NOTE",
                  "The current workspace contains direct evidence for Days 4-9 and dated baseline evidence for Day 1. Day 2 and Day 3 status is supported by consolidated campaign totals, dated website changelogs and earlier manager reports; their dedicated current-day evidence files are not present in the active evidence folder. This is recorded as an evidence-packaging gap, not hidden.", fill=AMBER_BG, accent=AMBER),
          Spacer(1, 5 * mm),
          P("Historical status retained separately", H2),
          bullet("Original Plan Days 1, 2 and 5 were previously recorded Complete."),
          bullet("Original Plan Day 3 remains Permanently Blocked / Skipped and is not relabelled by the current Compressed Day 3."),
          bullet("Original Plan Day 4 remains Monitoring / Blocked unless authenticated measurement evidence closes it."),
          PageBreak()]

# Page 4 - Day 1-4
story += [P("3. Day-by-Day Audit Trail - Days 1 to 4", H1),
          data_table(["Day", "Status", "Work completed", "Evidence / limitation"], [
              ("Day 1\n1 Sep", "COMPLETE", "Campaign baseline frozen; priority landing pages, audiences, exclusions, access register, responsibility matrix and evidence rules created.", "Dated README, campaign register and rendered Day 1 manager report. No external action was claimed."),
              ("Day 2", "COMPLETE - EVIDENCE GAP", "Prospect Wave A research/scoring produced a cumulative qualified pipeline of 36 prospects with contact routes and page-level angles.", "The 36 total is retained in current reports. The dedicated full Day 2 prospect artifact is not present in the active folder and should be re-exported at closeout."),
              ("Day 3", "COMPLETE - CONTROLLED", "Asset sprint consolidated the live Home Project Planning Checklist and Pakistan Fabrication Quote-Readiness Guide brief, with safe landing-page and editorial positioning.", "The live checklist was later reverified on Day 4. Dedicated current Day 3 packaging is incomplete; no external placement was claimed."),
              ("Day 4\n2 Sep", "COMPLETE", "Audited 10 public brand/mention records, prioritized 6 correction or reclamation actions, verified the checklist destination and created a 10-row outreach tracker.", "Title, H1, canonical, robots, substantive body and internal links passed rendered production checks."),
          ], [17 * mm, 31 * mm, 67 * mm, 53 * mm], font_size=7.0),
          Spacer(1, 6 * mm),
          P("Day 4 public-footprint findings", H2),
          bullet("LinkedIn company profile and public discovery records were checked for consistency and stale wording."),
          bullet("Potential corrections were queued rather than edited without account access."),
          bullet("The production checklist hold was cleared before outreach used the URL."),
          Spacer(1, 5 * mm),
          callout("WHY DAYS 2-3 ARE NOT OVERSTATED",
                  "They are counted as completed controlled work because their campaign outputs feed the verified Day 4-8 execution. However, the missing dedicated evidence exports are explicitly carried as a documentation gap for Day 14 reconciliation.", fill=BLUE_BG, accent=BLUE),
          PageBreak()]

# Page 5 - Day 5-9
story += [P("4. Day-by-Day Audit Trail - Days 5 to 9", H1),
          data_table(["Day", "Status", "Work completed", "Open outcome"], [
              ("Day 5", "COMPLETE", "Prepared 20 personalized sender-ready messages with unique subjects, destination match, non-spam value reason and QA checklist.", "External sends were zero at the Day 5 checkpoint; later executed under authorization."),
              ("Day 6", "COMPLETE", "Sent two authorized batches totaling 13 email attempts. Every unique subject was observed in Gmail Sent.", "Three original addresses later bounced; send attempts were retained but not treated as delivered."),
              ("Day 7", "COMPLETE", "Monitored Gmail, recorded three initial bounces, verified corrected official routes, and captured Dawn Prism's automated receipt acknowledgment.", "No human/editorial acceptance and no backlink. Dawn decision checkpoint: 9 Sep."),
              ("Day 8", "COMPLETE", "Sent an authorized eight-email corrected-route batch. All eight subjects appeared in Sent; seven had no immediate failure notice.", "Zameen blog address returned 550 5.1.1. Remaining form/WhatsApp routes were isolated."),
              ("Day 9", "IN PROGRESS / BLOCKED", "Inspected Zameen, ODBP and Faisal Raza routes without transmitting form or WhatsApp data.", "Needs approved phone number, WhatsApp QR login, and ODBP security-check completion/manual handling."),
          ], [17 * mm, 32 * mm, 69 * mm, 50 * mm], font_size=6.9),
          Spacer(1, 5 * mm),
          P("Current remaining-route blockers", H2),
          data_table(["Prospect", "Prepared route", "Blocker / owner action"], [
              ("Zameen", "Official contact form", "Form requires an approved Pakistan phone/WhatsApp number. Project manager supplies the business number, then approves submission at action time."),
              ("ODBP", "Official form / 0333 3377774", "Interactive page remained behind its browser security check. User may complete the check or handle the phone route manually."),
              ("Faisal Raza Architecture", "WhatsApp +92 332 4235332", "Destination verified; WhatsApp Web needs user QR login before message preparation and final send approval."),
          ], [43 * mm, 48 * mm, 77 * mm], font_size=7.3),
          Spacer(1, 5 * mm),
          callout("DAY 9 CLOSURE RULE",
                  "Day 9 is not counted complete yet. It closes only when the approved remaining route actions are executed with receipts, or when the project manager formally reclassifies them as manual handoff with an owner and due date.", fill=RED_BG, accent=RED),
          PageBreak()]

# Page 6 - Outreach verification
story += [P("5. Outreach Execution and Delivery Verification", H1),
          P("The following records summarize unique prospect status after 21 send attempts. Corrected-address retries are consolidated under the same organization.", BODY),
          data_table(["Prospect group", "Unique prospects", "Current state"], [
              ("No failure notice", "17", "At least one send attempt has no address-level failure notice at the current checkpoint."),
              ("Failed route still unresolved", "1", "Zameen blog email failed; official contact form remains."),
              ("No email/form/WhatsApp submission yet", "2", "ODBP and Faisal Raza remain blocked on live route access."),
              ("Automated acknowledgment", "1", "Dawn Prism confirmed receipt; not a human acceptance."),
              ("Verified placement/backlink", "0", "No publisher page has been verified live."),
          ], [48 * mm, 30 * mm, 90 * mm], font_size=7.4),
          Spacer(1, 5 * mm),
          P("Address failures and corrective action", H2),
          data_table(["Organization", "Failed route", "Correction outcome"], [
              ("Constructors Association of Pakistan", "info@cappak.org", "Retried via official alternative cappk2011@gmail.com; no failure notice at checkpoint."),
              ("ASDS", "pr@asds.com.pk", "Retried via official general address info@asds.com.pk; no failure notice at checkpoint."),
              ("Pakistan Green Building Council", "chapters@pakistangbc.org", "Retried via official info@pakistangbc.org; no failure notice at checkpoint."),
              ("Zameen", "blog@zameen.com", "550 5.1.1 failure; do not guess another address. Use official form."),
          ], [53 * mm, 47 * mm, 68 * mm], font_size=7.1),
          Spacer(1, 5 * mm),
          P("Verified send batches", H2),
          bullet("Batch A: 7 verified-email messages sent; 3 original addresses later failed."),
          bullet("Batch B: 6 additional verified-email messages sent; all six subjects verified in Sent."),
          bullet("Batch C: 8 new/corrected messages sent; all eight subjects verified in Sent; Zameen failed immediately."),
          bullet("Total: 21 send attempts across 18 unique prospects, with 17 unique prospects retaining a no-failure-notice send."),
          Spacer(1, 5 * mm),
          callout("DELIVERY LANGUAGE",
                  "This report intentionally says no-failure-notice rather than delivered. Gmail Sent proves transmission from the mailbox; only the absence of a bounce was observed for 17 prospects.", fill=AMBER_BG, accent=AMBER),
          PageBreak()]

# Page 7 - Blocked and undone
story += [P("6. Blocked, Monitoring and Undone Register", H1),
          data_table(["Item", "State", "Why it is open", "Closure evidence"], [
              ("Zameen form", "BLOCKED", "Approved business phone number missing.", "Form success confirmation plus timestamp."),
              ("ODBP route", "BLOCKED", "Interactive site security check prevents controlled form access.", "Form receipt, message ID or assigned manual owner proof."),
              ("Faisal Raza WhatsApp", "BLOCKED", "WhatsApp Web session not linked by QR.", "Sent WhatsApp message timestamp/screenshot."),
              ("Dawn Prism", "MONITORING", "Automated receipt only; one-week editorial window.", "Human reply or final no-response decision on 9 Sep."),
              ("Other outreach", "MONITORING", "Publishers control reply and publication timing.", "Reply, acceptance or verified live placement URL."),
              ("Backlinks", "UNDONE EXTERNAL OUTCOME", "No live publisher backlink verified yet.", "Public URL, target, context, rel attribute and date."),
              ("Wave B expansion", "UNDONE", "Current pipeline is 36 vs target 60-80.", "24-44 additional qualified, deduplicated prospects."),
              ("Message expansion", "UNDONE", "Current total is 20 vs target 40-60.", "20-40 additional personalized messages with QA."),
              ("Follow-ups", "UNDONE / NOT YET DUE", "Follow-ups must respect cadence and verified first-touch dates.", "One concise due follow-up with receipt; silent rows closed after sequence."),
              ("Final verification", "UNDONE", "Scheduled for Day 14.", "Reconciled tracker, KPI dashboard, evidence index and monitoring handoff."),
          ], [38 * mm, 32 * mm, 55 * mm, 43 * mm], font_size=6.7),
          Spacer(1, 5 * mm),
          callout("PRIMARY RISK",
                  "Volume targets are not yet met and publisher outcomes remain zero. The safe response is to expand qualified opportunities and useful content angles, not to lower relevance standards or buy links.", fill=RED_BG, accent=RED),
          PageBreak()]

# Page 8 - Remaining plan
story += [P("7. Remaining Six-Day Completion Plan", H1),
          P("Six compressed campaign days remain: Days 9-14. The plan below closes controllable work while keeping publisher and Google outcomes in Monitoring when necessary.", BODY),
          data_table(["Day", "Execution plan", "Acceptance criteria", "Dependency"], [
              ("Day 9", "Close Zameen, ODBP and Faisal Raza routes; update bounce and response log.", "Three routes have receipts or formal manual owners/due dates.", "Approved phone number, WhatsApp QR login, ODBP access/manual owner."),
              ("Day 10", "Digital PR and resource wave: useful expert contribution, broken-link or replacement-resource pitches.", "Opportunity-level queue and authorized sends; no fabricated statistics.", "Sender authorization for every new batch."),
              ("Day 11", "Monitor replies, mentions, referral signals and live placements; inspect quality and indexability.", "Every claimed placement opened and target/context/rel verified.", "Publisher action; analytics access if referral data is requested."),
              ("Day 12", "Reconcile tracker, expand Wave B, close duplicates, calculate attempt/failure/response metrics.", "60-80 qualified prospects or evidence-backed shortfall; 40-60 messages or shortfall explanation.", "Research time and recipient quality gate."),
              ("Day 13", "Send only cadence-due follow-ups; close silent sequences and assign owners to live conversations.", "Receipts for due follow-ups; no premature or repeated chasing.", "First-touch dates and action-time authorization."),
              ("Day 14", "Final verification and management closeout; create 30-day outcome-monitoring handoff.", "Final tracker, evidence index, KPI dashboard, blocker owners and review dates.", "All evidence folders available and reconciled."),
          ], [17 * mm, 62 * mm, 57 * mm, 32 * mm], font_size=6.7),
          Spacer(1, 5 * mm),
          P("Immediate project-manager actions", H2),
          bullet("Provide one approved Get Estimates business phone/WhatsApp number for Zameen."),
          bullet("Link WhatsApp Web by QR for the Faisal Raza route, then approve the exact send."),
          bullet("Complete ODBP's browser check or assign the phone route to a named manual owner."),
          bullet("Do not send routine follow-ups before the agreed cadence; Dawn Prism decision review is 9 September."),
          bullet("Approve the next sender batch only after prospect relevance and destination QA are attached."),
          PageBreak()]

# Page 9 - Evidence and conclusion
story += [P("8. Verification Index and Management Conclusion", H1),
          P("Evidence reviewed", H2),
          data_table(["Evidence set", "What it supports"], [
              ("output/seo/off-page/2026-09-01/README.md and campaign-register.md", "Day 1 baseline, targets, exclusions, access controls and evidence vocabulary."),
              ("output/documents/Get-Estimates-14-Day-Off-Page-SEO-Plan.docx", "Campaign targets, Days 1-14 schedule, quality gates and closeout rules."),
              ("output/seo/off-page/2026-09-02/day-04/*", "Public mention audit, production checklist verification and Priority A tracker."),
              ("output/seo/off-page/2026-09-02/day-05/*", "20-message sender-ready pack and QA checklist."),
              ("output/seo/off-page/2026-09-02/day-06/*", "First 13 email send attempts and Sent-folder evidence."),
              ("output/seo/off-page/2026-09-02/day-07/*", "Bounce monitoring, corrected routes and Dawn acknowledgment."),
              ("output/seo/off-page/2026-09-02/day-08/*", "Eight-email corrected batch and Zameen failure."),
              ("output/seo/off-page/2026-09-02/day-09/*", "Live route requirements and current blockers."),
              ("Gmail Sent and Inbox checks on 2 Sep 2026", "Unique subjects, four bounce notices and one automated receipt acknowledgment."),
              ("Daily 08:30 automation", "Current checkpoint and future monitoring instructions."),
          ], [81 * mm, 87 * mm], font_size=7.0),
          Spacer(1, 5 * mm),
          callout("MANAGEMENT CONCLUSION",
                  "Off-page SEO is operationally 57.1% complete under the current 14-day schedule. The team has built the foundation, qualified 36 prospects, prepared 20 tailored messages and executed 21 email attempts across 18 unique prospects. Six campaign days remain. Day 9 cannot close until the three remaining routes receive required access or formal manual ownership."),
          Spacer(1, 5 * mm),
          callout("WHAT COMPLETION WILL MEAN",
                  "Day 14 can close the controllable sprint with transparent shortfalls and a 30-day monitoring handoff. It cannot guarantee backlinks, rankings, traffic or leads. Those outcomes remain evidence-based Monitoring until publishers and search engines act.", fill=BLUE_BG, accent=BLUE),
          Spacer(1, 6 * mm),
          P("Recommended status for the project manager", H2),
          bullet("Overall: IN PROGRESS - 8/14 compressed days complete."),
          bullet("Day 9: BLOCKED / IN PROGRESS on phone, WhatsApp login and ODBP route access."),
          bullet("External outcomes: MONITORING - 0 human acceptances, 0 placements, 0 verified backlinks."),
          bullet("Next review: immediate after route access; Dawn Prism decision checkpoint 9 September 2026."),
          Spacer(1, 9 * mm),
          P("Prepared with evidence-first reporting. Unsupported completion, backlink and ranking claims are intentionally excluded.", SUBTITLE)]


doc = SimpleDocTemplate(
    str(OUT), pagesize=A4, rightMargin=21 * mm, leftMargin=21 * mm,
    topMargin=18 * mm, bottomMargin=17 * mm,
    title="Get Estimates Off-Page SEO Complete Progress Report - 2 September 2026",
    author="Get Estimates SEO Operations",
    subject="Verified campaign progress, blockers and remaining plan",
)
doc.build(story, onFirstPage=page_header_footer, onLaterPages=page_header_footer)
print(OUT)
