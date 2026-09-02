from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import (
    BaseDocTemplate,
    Frame,
    Image,
    KeepTogether,
    PageBreak,
    PageTemplate,
    Paragraph,
    Spacer,
    Table,
    TableStyle,
)


ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "output" / "pdf" / "Get-Estimates-Office-Suite-WhatsApp-Migration-Plan.pdf"
LOGO = ROOT / "apps" / "office_suite" / "assets" / "images" / "app_logo.png"

PAGE_W, PAGE_H = A4
GREEN = colors.HexColor("#1C513D")
MID_GREEN = colors.HexColor("#4E9475")
MINT = colors.HexColor("#EAF5F0")
PALE = colors.HexColor("#F7FAF8")
GOLD = colors.HexColor("#D7A52D")
INK = colors.HexColor("#16231E")
MUTED = colors.HexColor("#62736B")
LINE = colors.HexColor("#D8E5DF")
RED = colors.HexColor("#A13B35")
WHITE = colors.white


def header_footer(canvas, doc):
    canvas.saveState()
    if doc.page > 1:
        canvas.setFillColor(GREEN)
        canvas.rect(0, PAGE_H - 14 * mm, PAGE_W, 14 * mm, fill=1, stroke=0)
        canvas.setFillColor(WHITE)
        canvas.setFont("Helvetica-Bold", 9)
        canvas.drawString(18 * mm, PAGE_H - 9 * mm, "GET ESTIMATES / OFFICE SUITE")
        canvas.setFont("Helvetica", 8)
        canvas.drawRightString(PAGE_W - 18 * mm, PAGE_H - 9 * mm, "WhatsApp Support Migration Plan")

    canvas.setStrokeColor(LINE)
    canvas.line(18 * mm, 14 * mm, PAGE_W - 18 * mm, 14 * mm)
    canvas.setFillColor(MUTED)
    canvas.setFont("Helvetica", 7.5)
    canvas.drawString(18 * mm, 9 * mm, "Prepared 1 September 2026 | Implementation blueprint")
    canvas.drawRightString(PAGE_W - 18 * mm, 9 * mm, f"Page {doc.page}")
    canvas.restoreState()


class NumberedDocTemplate(BaseDocTemplate):
    def __init__(self, filename):
        super().__init__(
            filename,
            pagesize=A4,
            leftMargin=18 * mm,
            rightMargin=18 * mm,
            topMargin=21 * mm,
            bottomMargin=20 * mm,
            title="Get Estimates Office Suite WhatsApp Migration Plan",
            author="Get Estimates",
            subject="Plan to replace WhatChimp support operations with Office Suite and Meta WhatsApp Cloud API",
        )
        frame = Frame(
            self.leftMargin,
            self.bottomMargin,
            self.width,
            self.height,
            id="body",
            leftPadding=0,
            rightPadding=0,
            topPadding=0,
            bottomPadding=0,
        )
        self.addPageTemplates(PageTemplate(id="main", frames=[frame], onPage=header_footer))


styles = getSampleStyleSheet()
styles.add(ParagraphStyle(
    name="CoverEyebrow", parent=styles["Normal"], fontName="Helvetica-Bold",
    fontSize=9, leading=12, textColor=MID_GREEN, tracking=1.4, spaceAfter=7 * mm,
))
styles.add(ParagraphStyle(
    name="CoverTitle", parent=styles["Title"], fontName="Helvetica-Bold",
    fontSize=29, leading=34, textColor=GREEN, alignment=TA_LEFT, spaceAfter=5 * mm,
))
styles.add(ParagraphStyle(
    name="CoverSub", parent=styles["Normal"], fontName="Helvetica",
    fontSize=13, leading=19, textColor=MUTED, spaceAfter=8 * mm,
))
styles.add(ParagraphStyle(
    name="H1x", parent=styles["Heading1"], fontName="Helvetica-Bold",
    fontSize=20, leading=24, textColor=GREEN, spaceBefore=2 * mm, spaceAfter=5 * mm,
))
styles.add(ParagraphStyle(
    name="H2x", parent=styles["Heading2"], fontName="Helvetica-Bold",
    fontSize=13.5, leading=17, textColor=GREEN, spaceBefore=4 * mm, spaceAfter=2.5 * mm,
))
styles.add(ParagraphStyle(
    name="Bodyx", parent=styles["BodyText"], fontName="Helvetica",
    fontSize=9.4, leading=14, textColor=INK, spaceAfter=2.5 * mm,
))
styles.add(ParagraphStyle(
    name="Smallx", parent=styles["BodyText"], fontName="Helvetica",
    fontSize=8, leading=11, textColor=MUTED,
))
styles.add(ParagraphStyle(
    name="Bulletx", parent=styles["BodyText"], fontName="Helvetica",
    fontSize=9.2, leading=13.5, textColor=INK, leftIndent=5 * mm,
    firstLineIndent=-3.5 * mm, bulletIndent=0, spaceAfter=1.5 * mm,
))
styles.add(ParagraphStyle(
    name="CalloutTitle", parent=styles["Normal"], fontName="Helvetica-Bold",
    fontSize=10.5, leading=14, textColor=GREEN, spaceAfter=1.5 * mm,
))
styles.add(ParagraphStyle(
    name="CalloutBody", parent=styles["Normal"], fontName="Helvetica",
    fontSize=9, leading=13, textColor=INK,
))
styles.add(ParagraphStyle(
    name="Flow", parent=styles["Normal"], fontName="Courier-Bold",
    fontSize=8.4, leading=13.5, textColor=GREEN, alignment=TA_CENTER,
))
styles.add(ParagraphStyle(
    name="TableHead", parent=styles["Normal"], fontName="Helvetica-Bold",
    fontSize=8, leading=10, textColor=WHITE,
))
styles.add(ParagraphStyle(
    name="TableCell", parent=styles["Normal"], fontName="Helvetica",
    fontSize=7.6, leading=10.2, textColor=INK,
))


def p(text, style="Bodyx"):
    return Paragraph(text, styles[style])


def bullet(text):
    return Paragraph(f"<bullet>&bull;</bullet>{text}", styles["Bulletx"])


def section(number, title):
    return p(f"{number}. {title}", "H1x")


def callout(title, body, color=MINT):
    table = Table([[p(title, "CalloutTitle")], [p(body, "CalloutBody")]], colWidths=[174 * mm])
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), color),
        ("BOX", (0, 0), (-1, -1), 0.8, LINE),
        ("LEFTPADDING", (0, 0), (-1, -1), 5 * mm),
        ("RIGHTPADDING", (0, 0), (-1, -1), 5 * mm),
        ("TOPPADDING", (0, 0), (-1, 0), 4 * mm),
        ("BOTTOMPADDING", (0, 1), (-1, -1), 4 * mm),
    ]))
    return table


def matrix(headers, rows, widths):
    data = [[p(h, "TableHead") for h in headers]] + [
        [p(str(cell), "TableCell") for cell in row] for row in rows
    ]
    table = Table(data, colWidths=widths, repeatRows=1, hAlign="LEFT")
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), GREEN),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [WHITE, PALE]),
        ("GRID", (0, 0), (-1, -1), 0.45, LINE),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 3 * mm),
        ("RIGHTPADDING", (0, 0), (-1, -1), 3 * mm),
        ("TOPPADDING", (0, 0), (-1, -1), 2.5 * mm),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 2.5 * mm),
    ]))
    return table


def build_story():
    story = []

    # Cover
    if LOGO.exists():
        img = Image(str(LOGO), width=30 * mm, height=30 * mm)
        img.hAlign = "LEFT"
        story.extend([img, Spacer(1, 14 * mm)])
    story.append(p("GET ESTIMATES / OFFICE SUITE", "CoverEyebrow"))
    story.append(p("Direct WhatsApp Support Migration Plan", "CoverTitle"))
    story.append(p(
        "A phased blueprint to replace WhatChimp support operations with an Office Suite-owned omnichannel desk powered by Firebase and Meta WhatsApp Cloud API.",
        "CoverSub",
    ))
    story.append(Spacer(1, 7 * mm))
    story.append(callout(
        "Recommended outcome",
        "Keep the website and Homeowner chatbot experience unchanged. Move human support operations, assignment, templates, message history, delivery tracking, resolution, and reporting into Office Suite. Use Meta only as the WhatsApp transport.",
    ))
    story.append(Spacer(1, 14 * mm))
    cover_meta = Table([
        [p("DOCUMENT", "Smallx"), p("Implementation plan", "Bodyx")],
        [p("SCOPE", "Smallx"), p("Website, Homeowner app, Office Suite, Firebase, WhatsApp", "Bodyx")],
        [p("STATUS", "Smallx"), p("Planning - no deployment performed", "Bodyx")],
        [p("DATE", "Smallx"), p("1 September 2026", "Bodyx")],
    ], colWidths=[33 * mm, 120 * mm])
    cover_meta.setStyle(TableStyle([
        ("LINEBELOW", (0, 0), (-1, -1), 0.5, LINE),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 0),
        ("RIGHTPADDING", (0, 0), (-1, -1), 3 * mm),
        ("TOPPADDING", (0, 0), (-1, -1), 2.5 * mm),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 2.5 * mm),
    ]))
    story.append(cover_meta)
    story.append(PageBreak())

    # Executive overview
    story.append(section("01", "Executive direction"))
    story.append(p(
        "Office Suite already reads customer support records from the shared <b>support_threads</b> queue and can store agent replies. The remaining gap is direct WhatsApp channel ownership: inbound webhooks, outbound delivery, templates, conversation-window enforcement, assignments, delivery states, and customer history.",
    ))
    story.append(p("Target operating model", "H2x"))
    flow = Table([[p("Website / Homeowner App / WhatsApp", "Flow")], [p("DOWN", "Smallx")], [p("Shared Firebase Support Backend", "Flow")], [p("DOWN", "Smallx")], [p("support_threads", "Flow")], [p("DOWN", "Smallx")], [p("Office Suite Support Desk", "Flow")], [p("DOWN", "Smallx")], [p("Meta WhatsApp Cloud API -> Customer", "Flow")]], colWidths=[174 * mm])
    flow.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (0, -1), PALE),
        ("BOX", (0, 0), (-1, -1), 0.8, LINE),
        ("ALIGN", (0, 0), (-1, -1), "CENTER"),
        ("TOPPADDING", (0, 0), (-1, -1), 2.3 * mm),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 2.3 * mm),
    ]))
    story.append(flow)
    story.append(Spacer(1, 5 * mm))
    story.append(p("Ownership after migration", "H2x"))
    story.append(matrix(
        ["Capability", "Current owner", "Target owner"],
        [
            ["AI guidance and structured responses", "Shared chatbot Worker", "Keep initially; later move to Firebase if desired"],
            ["Human support inbox", "WhatChimp / partial Office Suite", "Office Suite"],
            ["Ticket and transcript storage", "Firebase support_threads", "Firebase support_threads"],
            ["WhatsApp inbound and outbound", "WhatChimp", "Firebase backend + Meta Cloud API"],
            ["Assignment, status and audit", "WhatChimp / manual", "Office Suite"],
            ["Templates outside 24-hour window", "WhatChimp", "Office Suite template picker + secure backend"],
        ],
        [63 * mm, 50 * mm, 61 * mm],
    ))
    story.append(Spacer(1, 5 * mm))
    story.append(callout(
        "Migration boundary",
        "WhatChimp is removed as an operator platform. Meta remains necessary as the official WhatsApp delivery network. Office Suite must never contain the Meta access token; all sending stays server-side.",
        colors.HexColor("#FFF7E2"),
    ))
    story.append(PageBreak())

    # Phases 1-3
    story.append(section("02", "Backend and data foundation"))
    story.append(p("Phase 1 - Preserve the working chatbot", "H2x"))
    for text in [
        "Keep the current /api/chat response engine during the first release.",
        "Preserve website and Homeowner app cards, buttons, estimation guidance, tickets, ratings, and human handoff.",
        "Disable only the WhatChimp webhook path after direct Meta delivery passes acceptance.",
        "Make no customer-facing UI redesign part of this migration.",
    ]:
        story.append(bullet(text))

    story.append(p("Phase 2 - Direct Meta WhatsApp backend", "H2x"))
    story.append(matrix(
        ["Backend capability", "Responsibility"],
        [
            ["whatsappSupportWebhook", "Verify Meta webhook requests; ingest text, media, status and contact events; reject invalid or replayed requests."],
            ["sendSupportWhatsAppMessage", "Authenticated Office Suite send path for free-text replies inside the active 24-hour customer-service window."],
            ["sendSupportWhatsAppTemplate", "Send only approved templates outside the 24-hour window and validate every required variable."],
            ["Delivery-state processor", "Update queued, sent, delivered, read and failed states from Meta callbacks."],
            ["Idempotency layer", "Use Meta message IDs so webhook retries never create duplicate messages."],
        ],
        [58 * mm, 116 * mm],
    ))

    story.append(p("Phase 3 - Shared support contract", "H2x"))
    for text in [
        "Use support_threads as the canonical conversation root for every customer channel.",
        "Store messages in support_threads/{threadId}/messages rather than embedded arrays.",
        "Add sourceChannel, customer phone, WhatsApp window expiry, assignment, unread count and last delivery status.",
        "Retain internal chat IDs for correlation but keep them hidden from customer-facing cards.",
        "Add root-authoritative Firestore rules and indexes before deploying app changes.",
    ]:
        story.append(bullet(text))
    story.append(Spacer(1, 3 * mm))
    story.append(callout(
        "Example thread",
        "Channel: WhatsApp | Customer: Ali Khan | Phone: +92 300 1234567 | Status: Open | Assigned to: Support Team 1 | Last query: I need an estimate for a main gate.",
    ))
    story.append(PageBreak())

    # Office suite
    story.append(section("03", "Office Suite Support Desk"))
    story.append(p(
        "Extend the existing Customer Tickets module instead of building a second inbox. The final workspace should function as the team\'s complete replacement for the WhatChimp dashboard.",
    ))
    story.append(p("Required operator experience", "H2x"))
    features = [
        ("Queue", "All, Website, Homeowner App and WhatsApp filters; open and unread counts; search by customer, phone or ticket."),
        ("Ownership", "Assign or reassign conversations to employees or teams; show queue age and current owner."),
        ("Conversation", "Complete customer and AI transcript with text, image, audio and document messages."),
        ("Composer", "Free-text mode inside 24 hours; approved-template selector outside 24 hours; variable preview before send."),
        ("Status", "Open, Pending, Resolved and Closed with reopen support and reason history."),
        ("Delivery", "Queued, sent, delivered, read and failed indicators with safe retry."),
        ("Collaboration", "Internal notes, mentions and a visible audit trail that customers cannot see."),
        ("Customer context", "Name, phone, platform, project category, estimate context, materials and prior tickets."),
        ("Reporting", "Response time, resolution time, volume by channel, agent workload, template usage and rating."),
    ]
    story.append(matrix(["Area", "Required behavior"], features, [40 * mm, 134 * mm]))
    story.append(Spacer(1, 5 * mm))
    story.append(p("Recommended permissions", "H2x"))
    story.append(matrix(
        ["Role", "Access"],
        [
            ["CX / Support", "View assigned queues, reply, use approved templates, add notes and update status."],
            ["Support supervisor", "View all queues, assign and reassign, reopen, monitor workload and export reports."],
            ["Super Admin", "Manage channel configuration, templates, roles, retention and integration health."],
            ["Customer", "Access only their own conversation; never see internal notes or employee-only metadata."],
        ],
        [45 * mm, 129 * mm],
    ))
    story.append(PageBreak())

    # Handoff and examples
    story.append(section("04", "Handoff and response examples"))
    story.append(p("Example A - Website customer requests a human expert", "H2x"))
    for text in [
        "Customer discusses a main gate estimate with the chatbot.",
        "The complete transcript, profile and estimate context are written to one support thread.",
        "Office Suite receives a new Website ticket with an unread badge.",
        "The agent opens the ticket and continues through WhatsApp from the same conversation record.",
        "Resolution and rating remain attached to the original ticket.",
    ]:
        story.append(bullet(text))
    story.append(callout(
        "Office Suite summary example",
        "Customer: Laiba | Source: Website chatbot | Project: Main gate | Material discussed: MS Steel | Estimated size: 12 x 7 feet | Last request: Human-confirmed estimate | WhatsApp: +92 300 1234567",
    ))

    story.append(p("Example B - Customer messages WhatsApp directly", "H2x"))
    for text in [
        "Meta sends the inbound webhook to Firebase.",
        "Firebase creates or updates the customer support thread and stores the Meta message ID.",
        "Office Suite shows the message immediately in the WhatsApp queue.",
        "The assigned employee replies from Office Suite; Firebase sends through Meta and records delivery status.",
    ]:
        story.append(bullet(text))

    story.append(p("Example C - Conversation window expired", "H2x"))
    story.append(callout(
        "Template-required state",
        "The composer disables free-text sending and shows approved templates. Example: Assalam-o-Alaikum {{customer_name}}, Support Team is following up on ticket {{ticket_id}}. Please reply here so we can continue helping you.",
        colors.HexColor("#FFF7E2"),
    ))
    story.append(Spacer(1, 4 * mm))
    story.append(p("Context that must follow every handoff", "H2x"))
    for text in [
        "Complete customer and assistant transcript",
        "Customer profile and verified WhatsApp number",
        "Project, room, design, material and estimate context",
        "Source app, page URL, session and ticket correlation",
        "Prior resolution, feedback and rating history",
    ]:
        story.append(bullet(text))
    story.append(PageBreak())

    # Cutover
    story.append(section("05", "Migration, security and cutover"))
    story.append(p("Safe migration sequence", "H2x"))
    migration_rows = [
        ["1", "Inventory", "Export available WhatChimp contacts, templates, agents and conversation history."],
        ["2", "Build", "Implement Firebase webhook, send APIs, delivery states, rules, indexes and monitoring."],
        ["3", "Office Suite", "Add channel filters, assignment, templates, delivery indicators and internal notes."],
        ["4", "Test number", "Validate with a Meta test number and non-production support employees."],
        ["5", "Shadow", "Ingest production-like traffic without allowing general outbound sending."],
        ["6", "Pilot", "Enable direct sending for a small support group and monitor errors and duplicates."],
        ["7", "Cutover", "Point the production Meta webhook to Firebase and disable WhatChimp automation."],
        ["8", "Retire", "Remove WhatChimp secrets and webhook code only after the rollback window closes."],
    ]
    story.append(matrix(["Step", "Stage", "Action"], migration_rows, [13 * mm, 30 * mm, 131 * mm]))

    story.append(p("Security controls", "H2x"))
    for text in [
        "Keep Meta tokens in Firebase Secret Manager or equivalent server-only configuration.",
        "Require authenticated Office Suite users, App Check and support-role authorization for send functions.",
        "Verify webhook signatures and timestamps; reject replays and oversized payloads.",
        "Record employee UID, timestamp, channel, template and delivery result for every outbound message.",
        "Redact sensitive values from logs and define message/media retention rules.",
        "Provide an integration health screen with last webhook, send failure rate and token/config status.",
    ]:
        story.append(bullet(text))

    story.append(p("Rollback", "H2x"))
    story.append(callout(
        "Rollback rule",
        "Keep a server-side channel flag during the migration window. If direct Meta sending fails, pause Office Suite outbound delivery, retain all messages in the queue, and restore the previous channel only after confirming that duplicate sends cannot occur.",
        colors.HexColor("#FCEDEB"),
    ))
    story.append(PageBreak())

    # Acceptance
    story.append(section("06", "Acceptance checklist"))
    checks = [
        "Website chatbot -> human expert -> Office Suite ticket",
        "Homeowner app -> human expert -> Office Suite ticket",
        "New WhatsApp message -> Office Suite unread conversation",
        "Office Suite reply -> WhatsApp delivery to the correct customer",
        "Customer reply -> same support thread without duplication",
        "Complete chatbot transcript and customer context visible to the agent",
        "Free-text reply works inside the 24-hour support window",
        "Approved template works outside the 24-hour support window",
        "Text, image, audio and document messages are retained correctly",
        "Sent, delivered, read and failed states update from Meta callbacks",
        "Employee assignment, reassignment and internal notes work",
        "Resolution, reopen and rating remain attached to the same ticket",
        "Duplicate or replayed webhook events do not create duplicate messages",
        "Role restrictions prevent unauthorized users from reading or sending",
        "WhatChimp can be disabled without a customer-facing support break",
    ]
    checklist_data = []
    for index, item in enumerate(checks, 1):
        checklist_data.append([p(str(index), "TableCell"), p("[  ]", "TableCell"), p(item, "TableCell")])
    checklist = Table(
        [[p("#", "TableHead"), p("Pass", "TableHead"), p("Acceptance journey", "TableHead")]] + checklist_data,
        colWidths=[12 * mm, 18 * mm, 144 * mm], repeatRows=1,
    )
    checklist.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), GREEN),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [WHITE, PALE]),
        ("GRID", (0, 0), (-1, -1), 0.45, LINE),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("ALIGN", (0, 1), (1, -1), "CENTER"),
        ("LEFTPADDING", (0, 0), (-1, -1), 3 * mm),
        ("RIGHTPADDING", (0, 0), (-1, -1), 3 * mm),
        ("TOPPADDING", (0, 0), (-1, -1), 2.4 * mm),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 2.4 * mm),
    ]))
    story.append(checklist)
    story.append(Spacer(1, 6 * mm))
    story.append(callout(
        "Definition of done",
        "The migration is complete when support staff can manage the full Website, Homeowner App and WhatsApp journey from Office Suite, customers receive correct WhatsApp replies through Meta, every message is auditable, and WhatChimp can remain disabled.",
    ))
    story.append(Spacer(1, 5 * mm))
    story.append(p("Deployment order", "H2x"))
    story.append(p(
        "1. Root Firebase rules and indexes  |  2. Firebase Functions and secrets  |  3. Office Suite build/hosting  |  4. Website/Homeowner endpoint configuration only if required  |  5. Meta webhook cutover  |  6. Live end-to-end acceptance.",
    ))

    return story


def main():
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    doc = NumberedDocTemplate(str(OUTPUT))
    doc.build(build_story())
    print(OUTPUT)


if __name__ == "__main__":
    main()
