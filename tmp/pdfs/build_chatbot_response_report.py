from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfbase import pdfmetrics
from reportlab.platypus import (
    BaseDocTemplate,
    Frame,
    KeepTogether,
    PageBreak,
    PageTemplate,
    Paragraph,
    Spacer,
    Table,
    TableStyle,
)


ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "output" / "pdf" / "get-estimates-chatbot-response-structure.pdf"
OUTPUT.parent.mkdir(parents=True, exist_ok=True)

PAGE_W, PAGE_H = A4
MARGIN_X = 17 * mm
MARGIN_TOP = 18 * mm
MARGIN_BOTTOM = 16 * mm

GREEN = colors.HexColor("#174D3A")
GREEN_2 = colors.HexColor("#2F7A5D")
MINT = colors.HexColor("#EAF5EF")
PALE = colors.HexColor("#F6F8F7")
AMBER = colors.HexColor("#E5A72F")
AMBER_PALE = colors.HexColor("#FFF5DD")
INK = colors.HexColor("#17211D")
MUTED = colors.HexColor("#607069")
BORDER = colors.HexColor("#CAD8D1")
RED = colors.HexColor("#A53B32")
RED_PALE = colors.HexColor("#FFF0EE")
WHITE = colors.white


styles = getSampleStyleSheet()
styles.add(ParagraphStyle(
    name="CoverTitle", parent=styles["Title"], fontName="Helvetica-Bold",
    fontSize=27, leading=32, textColor=WHITE, alignment=TA_LEFT,
    spaceAfter=8,
))
styles.add(ParagraphStyle(
    name="CoverSub", parent=styles["BodyText"], fontName="Helvetica",
    fontSize=11.5, leading=17, textColor=colors.HexColor("#DCECE5"),
))
styles.add(ParagraphStyle(
    name="H1x", parent=styles["Heading1"], fontName="Helvetica-Bold",
    fontSize=20, leading=24, textColor=GREEN, spaceBefore=2, spaceAfter=9,
))
styles.add(ParagraphStyle(
    name="H2x", parent=styles["Heading2"], fontName="Helvetica-Bold",
    fontSize=13, leading=16, textColor=GREEN, spaceBefore=7, spaceAfter=5,
))
styles.add(ParagraphStyle(
    name="Bodyx", parent=styles["BodyText"], fontName="Helvetica",
    fontSize=9.2, leading=13.5, textColor=INK, spaceAfter=5,
))
styles.add(ParagraphStyle(
    name="Smallx", parent=styles["BodyText"], fontName="Helvetica",
    fontSize=7.8, leading=10.5, textColor=MUTED,
))
styles.add(ParagraphStyle(
    name="TinyWhite", parent=styles["BodyText"], fontName="Helvetica-Bold",
    fontSize=7.5, leading=9, textColor=WHITE,
))
styles.add(ParagraphStyle(
    name="CardTitle", parent=styles["BodyText"], fontName="Helvetica-Bold",
    fontSize=10.2, leading=13, textColor=GREEN, spaceAfter=3,
))
styles.add(ParagraphStyle(
    name="HeaderCell", parent=styles["BodyText"], fontName="Helvetica-Bold",
    fontSize=8.6, leading=11, textColor=WHITE,
))
styles.add(ParagraphStyle(
    name="SectionTitle", parent=styles["Heading1"], fontName="Helvetica-Bold",
    fontSize=16.5, leading=18, textColor=GREEN, spaceBefore=0, spaceAfter=0,
))
styles.add(ParagraphStyle(
    name="ReportCode", parent=styles["Code"], fontName="Courier",
    fontSize=7.2, leading=9.5, textColor=INK, leftIndent=0,
))
styles.add(ParagraphStyle(
    name="Center", parent=styles["Bodyx"], alignment=TA_CENTER,
))
styles.add(ParagraphStyle(
    name="StatusGood", parent=styles["Smallx"], fontName="Helvetica-Bold",
    textColor=GREEN_2,
))
styles.add(ParagraphStyle(
    name="StatusWarn", parent=styles["Smallx"], fontName="Helvetica-Bold",
    textColor=RED,
))


def p(text, style="Bodyx"):
    return Paragraph(text, styles[style])


def badge(text, bg=GREEN_2):
    table = Table([[p(text.upper(), "TinyWhite")]], colWidths=[42 * mm])
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), bg),
        ("BOX", (0, 0), (-1, -1), 0, bg),
        ("LEFTPADDING", (0, 0), (-1, -1), 5),
        ("RIGHTPADDING", (0, 0), (-1, -1), 5),
        ("TOPPADDING", (0, 0), (-1, -1), 4),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
    ]))
    return table


def card(title, body, width=78 * mm, tone="green"):
    bg = MINT if tone == "green" else AMBER_PALE if tone == "amber" else PALE
    border = GREEN_2 if tone == "green" else AMBER if tone == "amber" else BORDER
    data = [[p(title, "CardTitle")], [p(body, "Bodyx")]]
    table = Table(data, colWidths=[width])
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), bg),
        ("BOX", (0, 0), (-1, -1), 0.8, border),
        ("LEFTPADDING", (0, 0), (-1, -1), 9),
        ("RIGHTPADDING", (0, 0), (-1, -1), 9),
        ("TOPPADDING", (0, 0), (-1, 0), 8),
        ("BOTTOMPADDING", (0, 1), (-1, -1), 8),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
    ]))
    return table


def section_label(number, title):
    row = Table([
        [p(number, "TinyWhite"), p(title, "SectionTitle")]
    ], colWidths=[11 * mm, 155 * mm], rowHeights=[14 * mm])
    row.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (0, 0), GREEN),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("ALIGN", (0, 0), (0, 0), "CENTER"),
        ("LEFTPADDING", (0, 0), (-1, -1), 0),
        ("RIGHTPADDING", (0, 0), (-1, -1), 5),
        ("TOPPADDING", (0, 0), (-1, -1), 2),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 5),
    ]))
    return KeepTogether([Spacer(1, 14 * mm), row])


def bullet_lines(items):
    return [p(f"- {item}", "Bodyx") for item in items]


def flow_box(title, detail, bg=MINT, border=GREEN_2):
    t = Table([[p(title, "CardTitle")], [p(detail, "Smallx")]], colWidths=[31 * mm])
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), bg),
        ("BOX", (0, 0), (-1, -1), 0.7, border),
        ("LEFTPADDING", (0, 0), (-1, -1), 5),
        ("RIGHTPADDING", (0, 0), (-1, -1), 5),
        ("TOPPADDING", (0, 0), (-1, -1), 6),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
    ]))
    return t


def arrow():
    return p("-&gt;", "Center")


class ReportDoc(BaseDocTemplate):
    def __init__(self, filename):
        super().__init__(
            filename,
            pagesize=A4,
            leftMargin=MARGIN_X,
            rightMargin=MARGIN_X,
            topMargin=MARGIN_TOP,
            bottomMargin=MARGIN_BOTTOM,
            title="Get Estimates Chatbot Response Structure",
            author="Get Estimates",
        )
        frame = Frame(
            MARGIN_X,
            MARGIN_BOTTOM,
            PAGE_W - 2 * MARGIN_X,
            PAGE_H - MARGIN_TOP - MARGIN_BOTTOM,
            id="main",
            leftPadding=0,
            rightPadding=0,
            topPadding=0,
            bottomPadding=0,
        )
        self.addPageTemplates(PageTemplate(id="standard", frames=[frame], onPage=self._decorate))

    def _decorate(self, canvas, doc):
        page = canvas.getPageNumber()
        canvas.saveState()
        if page == 1:
            canvas.setFillColor(GREEN)
            canvas.rect(0, PAGE_H - 107 * mm, PAGE_W, 107 * mm, stroke=0, fill=1)
            canvas.setFillColor(AMBER)
            canvas.rect(0, PAGE_H - 111 * mm, PAGE_W, 4 * mm, stroke=0, fill=1)
        else:
            canvas.setStrokeColor(BORDER)
            canvas.setLineWidth(0.5)
            canvas.line(MARGIN_X, PAGE_H - 12 * mm, PAGE_W - MARGIN_X, PAGE_H - 12 * mm)
            canvas.setFont("Helvetica-Bold", 7.5)
            canvas.setFillColor(GREEN)
            canvas.drawString(MARGIN_X, PAGE_H - 9 * mm, "GET ESTIMATES / CHATBOT RESPONSE STRUCTURE")
        canvas.setStrokeColor(BORDER)
        canvas.line(MARGIN_X, 11 * mm, PAGE_W - MARGIN_X, 11 * mm)
        canvas.setFont("Helvetica", 7.2)
        canvas.setFillColor(MUTED)
        canvas.drawString(MARGIN_X, 7 * mm, "Prepared 29 August 2026 | Product and engineering reference")
        canvas.drawRightString(PAGE_W - MARGIN_X, 7 * mm, f"Page {page}")
        canvas.restoreState()


story = []

# Page 1 - cover and lifecycle
story += [
    Spacer(1, 17 * mm),
    badge("Cross-platform response contract", AMBER),
    Spacer(1, 7 * mm),
    p("Get Estimates Chatbot<br/>Response Structure", "CoverTitle"),
    p(
        "How the website, homeowner app, shared Cloudflare Worker, WhatChimp, WhatsApp, "
        "Firebase support queue, and Support Team work together.",
        "CoverSub",
    ),
    Spacer(1, 39 * mm),
    p("One response engine, two customer interfaces, one support record", "H1x"),
    p(
        "The website and homeowner app send project questions to the same decision engine. "
        "The AI answers useful guidance questions directly. Exact quotations and explicit "
        "human requests are escalated with a complete conversation reference.",
    ),
    Spacer(1, 5 * mm),
]

flow = Table([
    [
        flow_box("1. Customer", "Website or homeowner app"), arrow(),
        flow_box("2. Shared Worker", "Classify intent and prepare reply"), arrow(),
        flow_box("3. Response", "AI guidance or Support handoff"), arrow(),
        flow_box("4. Support", "Transcript, reference, WhatsApp"),
    ]
], colWidths=[31*mm, 8*mm, 31*mm, 8*mm, 31*mm, 8*mm, 31*mm])
flow.setStyle(TableStyle([
    ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
    ("LEFTPADDING", (0, 0), (-1, -1), 0),
    ("RIGHTPADDING", (0, 0), (-1, -1), 0),
]))
story += [flow, Spacer(1, 7 * mm)]

summary = Table([
    [card("AI Assistant", "Answers materials, designs, architecture preparation, interiors, measurements, installation, maintenance, process, and pricing factors.", 79*mm, "green"),
     card("Support Team", "Handles exact or confirmed price, quotation, negotiation, final project facts, or an explicit request for a human.", 79*mm, "amber")]
], colWidths=[83*mm, 83*mm])
summary.setStyle(TableStyle([
    ("VALIGN", (0, 0), (-1, -1), "TOP"),
    ("LEFTPADDING", (0, 0), (-1, -1), 0),
    ("RIGHTPADDING", (0, 0), (-1, -1), 4),
]))
story += [summary, PageBreak()]

# Page 2 - contract and decision table
story += [
    section_label("01", "Universal response contract"),
    p("Every customer-facing channel receives the same four decision fields."),
    Spacer(1, 2 * mm),
]

contract = Table([
    [p("Field", "HeaderCell"), p("Type", "HeaderCell"), p("Meaning", "HeaderCell")],
    [p("reply"), p("string", "Smallx"), p("The customer-visible answer in the customer's language and script.")],
    [p("mode"), p("enum", "Smallx"), p("Either <b>AI Assistant</b> or <b>Support Team</b>.")],
    [p("handoff"), p("boolean", "Smallx"), p("True only when a human-reviewed action is required.")],
    [p("reason"), p("string", "Smallx"), p("Stable routing reason for analytics, QA, and support operations.")],
], colWidths=[29*mm, 27*mm, 110*mm], repeatRows=1)
contract.setStyle(TableStyle([
    ("BACKGROUND", (0, 0), (-1, 0), GREEN),
    ("TEXTCOLOR", (0, 0), (-1, 0), WHITE),
    ("GRID", (0, 0), (-1, -1), 0.5, BORDER),
    ("BACKGROUND", (0, 1), (-1, -1), PALE),
    ("VALIGN", (0, 0), (-1, -1), "TOP"),
    ("LEFTPADDING", (0, 0), (-1, -1), 7),
    ("RIGHTPADDING", (0, 0), (-1, -1), 7),
    ("TOPPADDING", (0, 0), (-1, -1), 6),
    ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
]))
story += [contract, Spacer(1, 6 * mm), p("Example API response", "H2x")]

code = """{
  \"reply\": \"Project pricing is affected by dimensions, material grade, finish, hardware and installation.\",
  \"mode\": \"AI Assistant\",
  \"handoff\": false,
  \"reason\": \"pricing_education\"
}"""
code_table = Table([[p(code.replace("\n", "<br/>").replace(" ", "&nbsp;"), "ReportCode")]], colWidths=[166*mm])
code_table.setStyle(TableStyle([
    ("BACKGROUND", (0, 0), (-1, -1), colors.HexColor("#EEF2F0")),
    ("BOX", (0, 0), (-1, -1), 0.7, BORDER),
    ("LEFTPADDING", (0, 0), (-1, -1), 10),
    ("RIGHTPADDING", (0, 0), (-1, -1), 10),
    ("TOPPADDING", (0, 0), (-1, -1), 8),
    ("BOTTOMPADDING", (0, 0), (-1, -1), 8),
]))
story += [code_table, Spacer(1, 5 * mm), p("Decision matrix", "H2x")]

decision = Table([
    [p("Customer intent", "HeaderCell"), p("Mode", "HeaderCell"), p("Handoff", "HeaderCell"), p("Response structure", "HeaderCell")],
    [p("Material, style, maintenance, process"), p("AI Assistant"), p("No"), p("Direct answer + practical guidance + one useful follow-up")],
    [p("Architecture or interior guidance"), p("AI Assistant"), p("No"), p("Conceptual planning help; never claim verified drawings or site facts")],
    [p("What affects price / economical comparison"), p("AI Assistant"), p("No"), p("Explain cost factors without currency figures")],
    [p("Exact price, confirmed estimate, quotation"), p("Support Team"), p("Yes"), p("Explain required details and open WhatsApp handoff")],
    [p("Negotiation, discount, explicit human request"), p("Support Team"), p("Yes"), p("Warm transfer with complete transcript reference")],
    [p("Unclear or low-confidence input"), p("AI Assistant"), p("No"), p("Ask for project category and exact decision needed")],
], colWidths=[48*mm, 29*mm, 19*mm, 70*mm], repeatRows=1)
decision.setStyle(TableStyle([
    ("BACKGROUND", (0, 0), (-1, 0), GREEN),
    ("TEXTCOLOR", (0, 0), (-1, 0), WHITE),
    ("GRID", (0, 0), (-1, -1), 0.45, BORDER),
    ("ROWBACKGROUNDS", (0, 1), (-1, -1), [WHITE, PALE]),
    ("VALIGN", (0, 0), (-1, -1), "TOP"),
    ("LEFTPADDING", (0, 0), (-1, -1), 5),
    ("RIGHTPADDING", (0, 0), (-1, -1), 5),
    ("TOPPADDING", (0, 0), (-1, -1), 5),
    ("BOTTOMPADDING", (0, 0), (-1, -1), 5),
]))
story += [decision, PageBreak()]

# Page 3 - platform structures
story += [
    section_label("02", "Platform-by-platform working structure"),
    p("The visible experience differs by platform, but routing and support ownership remain shared."),
    Spacer(1, 3 * mm),
]

platforms = [
    ("Website chat widget", "Website-only onboarding", [
        "Shows the minimal Full name and WhatsApp number form for a new website visitor.",
        "Sends message, recent history and website context to the shared Worker /api/chat endpoint.",
        "Displays reply text and optional inspiration design card.",
        "Shows Continue with this chat or Continue on WhatsApp after registration.",
    ], "green"),
    ("Homeowner app AI", "No registration form", [
        "Uses the authenticated homeowner session when available; guests can still ask for guidance.",
        "Uses the same shared Worker endpoint and response policy as the website.",
        "Signed-in user and AI exchanges are appended to homeowner_support_{uid}/messages.",
        "The existing Contact Support row opens WhatsApp without any homeowner UI redesign.",
    ], "green"),
    ("WhatChimp and WhatsApp", "Conversational delivery", [
        "Incoming WhatChimp webhook messages are classified by the same decision engine.",
        "The reply is sent through the configured WhatChimp WhatsApp sender.",
        "When handoff is true, the configured Support Team member is assigned.",
        "Website and app WhatsApp messages include a support reference for transcript matching.",
    ], "amber"),
]

for title, subtitle, bullets, tone in platforms:
    bg = MINT if tone == "green" else AMBER_PALE
    border = GREEN_2 if tone == "green" else AMBER
    content = [[p(title, "CardTitle"), p(subtitle, "StatusGood")],
               [Table([[p(f"- {b}", "Bodyx")] for b in bullets], colWidths=[150*mm]) , ""]]
    t = Table(content, colWidths=[116*mm, 50*mm])
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), bg),
        ("BOX", (0, 0), (-1, -1), 0.8, border),
        ("SPAN", (0, 1), (1, 1)),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("ALIGN", (1, 0), (1, 0), "RIGHT"),
        ("LEFTPADDING", (0, 0), (-1, -1), 9),
        ("RIGHTPADDING", (0, 0), (-1, -1), 9),
        ("TOPPADDING", (0, 0), (-1, -1), 7),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 7),
    ]))
    story += [t, Spacer(1, 4 * mm)]

story += [p("Shared request shape", "H2x")]
request_rows = [
    [p("Website", "CardTitle"), p("sessionId, userMessage, history, pageUrl, pageTitle, userProfile, extraContext")],
    [p("Homeowner", "CardTitle"), p("userMessage, history; authenticated uid is used only for support transcript persistence")],
    [p("WhatChimp", "CardTitle"), p("incoming text, phone, subscriberId; delivery and team assignment are returned for operations logging")],
]
request_table = Table(request_rows, colWidths=[35*mm, 131*mm])
request_table.setStyle(TableStyle([
    ("GRID", (0, 0), (-1, -1), 0.45, BORDER),
    ("ROWBACKGROUNDS", (0, 0), (-1, -1), [WHITE, PALE]),
    ("VALIGN", (0, 0), (-1, -1), "TOP"),
    ("LEFTPADDING", (0, 0), (-1, -1), 7),
    ("RIGHTPADDING", (0, 0), (-1, -1), 7),
    ("TOPPADDING", (0, 0), (-1, -1), 6),
    ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
]))
story += [request_table, PageBreak()]

# Page 4 - support handoff
story += [
    section_label("03", "Support handoff and transcript sharing"),
    p("The Support Team receives the conversation context before the customer begins the WhatsApp conversation."),
    Spacer(1, 3 * mm),
]

handoff_flow = Table([
    [flow_box("Trigger", "Exact quote or human requested", AMBER_PALE, AMBER), arrow(),
     flow_box("Persist", "Write normalized transcript to support_threads"), arrow(),
     flow_box("Reference", "Return stable GE-XXXXXXXX or homeowner thread id"), arrow(),
     flow_box("WhatsApp", "Open friendly greeting with project summary")],
], colWidths=[31*mm, 8*mm, 31*mm, 8*mm, 31*mm, 8*mm, 31*mm])
handoff_flow.setStyle(TableStyle([
    ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
    ("LEFTPADDING", (0, 0), (-1, -1), 0),
    ("RIGHTPADDING", (0, 0), (-1, -1), 0),
]))
story += [handoff_flow, Spacer(1, 6 * mm)]

story += [p("Firebase support record", "H2x")]
firebase_rows = [
    [p("Path", "HeaderCell"), p("Purpose", "HeaderCell")],
    [p("support_threads/website_support_{sessionId}"), p("One idempotent website support thread per browser session")],
    [p(".../messages/website_transcript_NNN"), p("Deterministic ordered website transcript messages; repeat clicks refresh instead of duplicate")],
    [p("support_threads/homeowner_support_{uid}"), p("Existing authenticated homeowner support thread shared with the Support Team")],
    [p(".../messages/{messageId}"), p("Homeowner and AI exchanges with sourceChannel = homeowner_ai_assistant")],
]
firebase_table = Table(firebase_rows, colWidths=[72*mm, 94*mm])
firebase_table.setStyle(TableStyle([
    ("BACKGROUND", (0, 0), (-1, 0), GREEN),
    ("TEXTCOLOR", (0, 0), (-1, 0), WHITE),
    ("GRID", (0, 0), (-1, -1), 0.45, BORDER),
    ("ROWBACKGROUNDS", (0, 1), (-1, -1), [WHITE, PALE]),
    ("VALIGN", (0, 0), (-1, -1), "TOP"),
    ("LEFTPADDING", (0, 0), (-1, -1), 6),
    ("RIGHTPADDING", (0, 0), (-1, -1), 6),
    ("TOPPADDING", (0, 0), (-1, -1), 6),
    ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
]))
story += [firebase_table, Spacer(1, 6 * mm)]

story += [p("Customer WhatsApp greeting", "H2x")]
greeting = (
    "Assalam-o-Alaikum, I need help from Get Estimates Support.<br/><br/>"
    "My name is [customer name].<br/>"
    "Project summary: [latest customer requirement]<br/>"
    "Support reference: GE-XXXXXXXX<br/><br/>"
    "I have already discussed my requirements with the Get Estimates AI Assistant. "
    "Please review the shared conversation and guide me with the next step."
)
greeting_box = Table([[p(greeting, "Bodyx")]], colWidths=[166*mm])
greeting_box.setStyle(TableStyle([
    ("BACKGROUND", (0, 0), (-1, -1), AMBER_PALE),
    ("BOX", (0, 0), (-1, -1), 0.9, AMBER),
    ("LEFTPADDING", (0, 0), (-1, -1), 11),
    ("RIGHTPADDING", (0, 0), (-1, -1), 11),
    ("TOPPADDING", (0, 0), (-1, -1), 10),
    ("BOTTOMPADDING", (0, 0), (-1, -1), 10),
]))
story += [greeting_box, Spacer(1, 5 * mm)]

privacy = Table([[p("Privacy rule", "CardTitle"), p("The complete transcript stays in Firebase. WhatsApp receives only the greeting, summary and support reference, avoiding a long or privacy-heavy URL.")]], colWidths=[31*mm, 135*mm])
privacy.setStyle(TableStyle([
    ("BACKGROUND", (0, 0), (-1, -1), MINT),
    ("BOX", (0, 0), (-1, -1), 0.7, GREEN_2),
    ("LEFTPADDING", (0, 0), (-1, -1), 8),
    ("RIGHTPADDING", (0, 0), (-1, -1), 8),
    ("TOPPADDING", (0, 0), (-1, -1), 7),
    ("BOTTOMPADDING", (0, 0), (-1, -1), 7),
    ("VALIGN", (0, 0), (-1, -1), "TOP"),
]))
story += [privacy, PageBreak()]

# Page 5 - examples
story += [
    section_label("04", "Representative response examples"),
    p("These examples show the intended structure, not a fixed template for every reply."),
    Spacer(1, 2 * mm),
]

examples = [
    ("Pricing education", "What affects the price of a main gate?", "AI Assistant", "No", "Explain dimensions, material grade, thickness, complexity, finish, hardware, access, transport and installation. Do not provide a currency figure.", "green"),
    ("Confirmed quotation", "Give me the exact price for a 12 x 8 main gate.", "Support Team", "Yes", "Explain that verified measurements and specifications are required, then offer the WhatsApp handoff and support reference.", "amber"),
    ("Interior guidance", "Help me plan a modern living room interior.", "AI Assistant", "No", "Give layout, palette, lighting, storage and material guidance; ask for room size, style and reference image.", "green"),
    ("Unclear question", "I do not understand your last answer.", "AI Assistant", "No", "Acknowledge possible misunderstanding and ask for category plus the exact decision: material, design, measurement, process or confirmed quote.", "green"),
    ("Explicit human request", "I want to talk to the Support Team.", "Support Team", "Yes", "Confirm the transfer, persist the transcript and open WhatsApp with the reference-based greeting.", "amber"),
]

for label, question, mode, handoff, response, tone in examples:
    bg = MINT if tone == "green" else AMBER_PALE
    border = GREEN_2 if tone == "green" else AMBER
    t = Table([
        [p(label, "CardTitle"), p(f"Mode: {mode}", "StatusGood" if tone == "green" else "StatusWarn"), p(f"Handoff: {handoff}", "Smallx")],
        [p(f"<b>Customer:</b> {question}"), "", ""],
        [p(f"<b>Response structure:</b> {response}"), "", ""],
    ], colWidths=[100*mm, 42*mm, 24*mm])
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), bg),
        ("BOX", (0, 0), (-1, -1), 0.7, border),
        ("SPAN", (0, 1), (2, 1)),
        ("SPAN", (0, 2), (2, 2)),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("ALIGN", (1, 0), (-1, 0), "RIGHT"),
        ("LEFTPADDING", (0, 0), (-1, -1), 8),
        ("RIGHTPADDING", (0, 0), (-1, -1), 8),
        ("TOPPADDING", (0, 0), (-1, -1), 6),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 6),
    ]))
    story += [t, Spacer(1, 3.5 * mm)]

story += [PageBreak()]

# Page 6 - status and verification
story += [
    section_label("05", "Verification and rollout status"),
    p("Status is separated into source verification, deployed verification and remaining production evidence."),
    Spacer(1, 3 * mm),
]

status = Table([
    [p("Component", "HeaderCell"), p("Status", "HeaderCell"), p("Evidence", "HeaderCell")],
    [p("Website UI and handoff"), p("LIVE - VERIFIED", "StatusGood"), p("Deployed browser check: website-only form, both continuation choices, correct WhatsApp greeting, visible chat input and zero console errors.")],
    [p("Firebase transcript ingress"), p("LIVE - VERIFIED", "StatusGood"), p("Function and hosting deployed. Synthetic handoff returned a stable thread/reference twice, confirming idempotency.")],
    [p("Enhanced Worker decision logic"), p("SOURCE - VERIFIED", "StatusGood"), p("Typecheck, seven routing cases, local API request, production dry-run, AI binding and Rate Limit binding passed.")],
    [p("Production Cloudflare Worker"), p("LOGIN BLOCKED", "StatusWarn"), p("Live Worker still uses the older escalation policy. Deployment requires the Cloudflare account that owns account d1ced7...")],
    [p("Homeowner application"), p("SOURCE - VERIFIED", "StatusGood"), p("No UI redesign. Full Flutter analysis passed. AI transcript sync and WhatsApp handoff are implemented.")],
    [p("Installed homeowner app"), p("DEVICE TEST PENDING", "StatusWarn"), p("No Android device was connected for install, WhatsApp launch or Firestore transcript verification.")],
    [p("WhatChimp support inbox"), p("LIVE TEST PENDING", "StatusWarn"), p("Requires production Worker deployment, WhatChimp webhook delivery and Support Team inbox confirmation.")],
], colWidths=[47*mm, 35*mm, 84*mm], repeatRows=1)
status.setStyle(TableStyle([
    ("BACKGROUND", (0, 0), (-1, 0), GREEN),
    ("TEXTCOLOR", (0, 0), (-1, 0), WHITE),
    ("GRID", (0, 0), (-1, -1), 0.45, BORDER),
    ("ROWBACKGROUNDS", (0, 1), (-1, -1), [WHITE, PALE]),
    ("VALIGN", (0, 0), (-1, -1), "TOP"),
    ("LEFTPADDING", (0, 0), (-1, -1), 6),
    ("RIGHTPADDING", (0, 0), (-1, -1), 6),
    ("TOPPADDING", (0, 0), (-1, -1), 4),
    ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
]))
story += [status, Spacer(1, 7 * mm)]

next_box = Table([
    [p("Final production sequence", "CardTitle")],
    [p("1. Complete Wrangler device login for the Cloudflare account owning d1ced7...<br/>"
       "2. Deploy the shared Worker with AI and Rate Limit bindings.<br/>"
       "3. Retest live pricing education, interior guidance, confirmed pricing and human handoff.<br/>"
       "4. Send a controlled WhatChimp message and confirm reply plus Support Team assignment.<br/>"
       "5. Install the homeowner build on a device and confirm WhatsApp launch plus transcript visibility.")],
], colWidths=[166*mm])
next_box.setStyle(TableStyle([
    ("BACKGROUND", (0, 0), (-1, 0), AMBER),
    ("BACKGROUND", (0, 1), (-1, 1), AMBER_PALE),
    ("BOX", (0, 0), (-1, -1), 0.8, AMBER),
    ("LEFTPADDING", (0, 0), (-1, -1), 9),
    ("RIGHTPADDING", (0, 0), (-1, -1), 9),
    ("TOPPADDING", (0, 0), (-1, -1), 5),
    ("BOTTOMPADDING", (0, 0), (-1, -1), 5),
]))
story += [next_box, Spacer(1, 7 * mm)]

story += [p("System ownership summary", "H2x")]
ownership = Table([
    [p("Decision policy", "CardTitle"), p("Shared Cloudflare Worker")],
    [p("Website registration", "CardTitle"), p("Website only")],
    [p("Homeowner identity", "CardTitle"), p("Existing app authentication; no new form")],
    [p("Support ownership", "CardTitle"), p("Firebase support_threads; Support Team via WhatChimp")],
    [p("Customer continuation", "CardTitle"), p("WhatsApp to 923111780222 with greeting and reference")],
], colWidths=[52*mm, 114*mm])
ownership.setStyle(TableStyle([
    ("GRID", (0, 0), (-1, -1), 0.45, BORDER),
    ("ROWBACKGROUNDS", (0, 0), (-1, -1), [WHITE, PALE]),
    ("VALIGN", (0, 0), (-1, -1), "TOP"),
    ("LEFTPADDING", (0, 0), (-1, -1), 7),
    ("RIGHTPADDING", (0, 0), (-1, -1), 7),
    ("TOPPADDING", (0, 0), (-1, -1), 3),
    ("BOTTOMPADDING", (0, 0), (-1, -1), 3),
]))
story += [ownership]


doc = ReportDoc(str(OUTPUT))
doc.build(story)
print(OUTPUT)
