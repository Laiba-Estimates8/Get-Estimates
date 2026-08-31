from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import (
    BaseDocTemplate,
    Flowable,
    Frame,
    HRFlowable,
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
OUTPUT = ROOT / "output" / "pdf" / "Get-Estimates-SEO-Technical-Report-2026-08-31.pdf"
LOGO = ROOT / "apps" / "website" / "public" / "get-estimates-logo-white.png"

PAGE_W, PAGE_H = A4
GREEN = colors.HexColor("#173F35")
GREEN_2 = colors.HexColor("#246B55")
GREEN_3 = colors.HexColor("#DCEAE4")
GOLD = colors.HexColor("#C49A52")
CREAM = colors.HexColor("#F4F0E7")
INK = colors.HexColor("#1D2723")
MUTED = colors.HexColor("#63706A")
LINE = colors.HexColor("#D9DFDC")
WHITE = colors.white
RED = colors.HexColor("#B7473A")
AMBER = colors.HexColor("#B67918")


styles = getSampleStyleSheet()
styles.add(ParagraphStyle(
    name="CoverEyebrow", fontName="Helvetica-Bold", fontSize=9, leading=12,
    textColor=GOLD, tracking=2.1, alignment=TA_LEFT, spaceAfter=7,
))
styles.add(ParagraphStyle(
    name="CoverTitle", fontName="Helvetica-Bold", fontSize=30, leading=34,
    textColor=WHITE, alignment=TA_LEFT, spaceAfter=12,
))
styles.add(ParagraphStyle(
    name="CoverSub", fontName="Helvetica", fontSize=12, leading=18,
    textColor=colors.HexColor("#D8E6DF"), alignment=TA_LEFT,
))
styles.add(ParagraphStyle(
    name="Section", fontName="Helvetica-Bold", fontSize=19, leading=24,
    textColor=GREEN, spaceBefore=3, spaceAfter=10,
))
styles.add(ParagraphStyle(
    name="Subsection", fontName="Helvetica-Bold", fontSize=12, leading=16,
    textColor=GREEN, spaceBefore=8, spaceAfter=6,
))
styles.add(ParagraphStyle(
    name="BodyGE", fontName="Helvetica", fontSize=9.2, leading=13.5,
    textColor=INK, spaceAfter=7,
))
styles.add(ParagraphStyle(
    name="SmallGE", fontName="Helvetica", fontSize=7.7, leading=10.5,
    textColor=MUTED,
))
styles.add(ParagraphStyle(
    name="CoverMetaLabel", fontName="Helvetica", fontSize=7.7, leading=10.5,
    textColor=colors.HexColor("#AFC5BC"),
))
styles.add(ParagraphStyle(
    name="CoverMetaValue", fontName="Helvetica-Bold", fontSize=9.2, leading=13.5,
    textColor=WHITE,
))
styles.add(ParagraphStyle(
    name="TableHead", fontName="Helvetica-Bold", fontSize=7.5, leading=9.5,
    textColor=WHITE,
))
styles.add(ParagraphStyle(
    name="TableBody", fontName="Helvetica", fontSize=7.4, leading=10,
    textColor=INK,
))
styles.add(ParagraphStyle(
    name="TableBodyBold", fontName="Helvetica-Bold", fontSize=7.4, leading=10,
    textColor=GREEN,
))
styles.add(ParagraphStyle(
    name="KpiNumber", fontName="Helvetica-Bold", fontSize=19, leading=21,
    textColor=GREEN, alignment=TA_CENTER,
))
styles.add(ParagraphStyle(
    name="KpiLabel", fontName="Helvetica", fontSize=7.5, leading=10,
    textColor=MUTED, alignment=TA_CENTER,
))
styles.add(ParagraphStyle(
    name="CalloutTitle", fontName="Helvetica-Bold", fontSize=10, leading=13,
    textColor=GREEN,
))
styles.add(ParagraphStyle(
    name="CalloutBody", fontName="Helvetica", fontSize=8.3, leading=12,
    textColor=INK,
))


class StatusPill(Flowable):
    def __init__(self, text, fill, width=28*mm, height=7*mm):
        super().__init__()
        self.text = text
        self.fill = fill
        self.width = width
        self.height = height

    def draw(self):
        c = self.canv
        c.setFillColor(self.fill)
        c.roundRect(0, 0, self.width, self.height, 3.5*mm, fill=1, stroke=0)
        c.setFillColor(WHITE)
        c.setFont("Helvetica-Bold", 7)
        c.drawCentredString(self.width/2, 2.25*mm, self.text.upper())


class ScoreBar(Flowable):
    def __init__(self, label, value, note, color=GREEN_2):
        super().__init__()
        self.label = label
        self.value = value
        self.note = note
        self.color = color
        self.width = 165*mm
        self.height = 13*mm

    def draw(self):
        c = self.canv
        c.setFont("Helvetica-Bold", 8)
        c.setFillColor(INK)
        c.drawString(0, 9*mm, self.label)
        c.setFont("Helvetica", 7)
        c.setFillColor(MUTED)
        c.drawRightString(self.width, 9*mm, self.note)
        bar_y = 3.2*mm
        c.setFillColor(colors.HexColor("#E7ECE9"))
        c.roundRect(0, bar_y, self.width, 3*mm, 1.5*mm, fill=1, stroke=0)
        c.setFillColor(self.color)
        c.roundRect(0, bar_y, self.width * max(0, min(100, self.value))/100, 3*mm, 1.5*mm, fill=1, stroke=0)


def p(text, style="BodyGE"):
    return Paragraph(text, styles[style])


def bullet(text):
    return Paragraph(f"<font color='#C49A52'>-</font> {text}", styles["BodyGE"])


def status(text):
    normalized = text.lower()
    fill = GREEN_2 if normalized == "complete" else AMBER if normalized in {"monitor", "pending"} else RED
    return StatusPill(text, fill)


def section_title(number, title):
    return KeepTogether([
        p(f"{number}  {title}", "Section"),
        HRFlowable(width="100%", thickness=1.2, color=GOLD, spaceAfter=9),
    ])


def styled_table(data, widths, row_bgs=None, repeat_rows=1):
    table = Table(data, colWidths=widths, repeatRows=repeat_rows, hAlign="LEFT")
    commands = [
        ("BACKGROUND", (0, 0), (-1, 0), GREEN),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 6),
        ("RIGHTPADDING", (0, 0), (-1, -1), 6),
        ("TOPPADDING", (0, 0), (-1, 0), 7),
        ("BOTTOMPADDING", (0, 0), (-1, 0), 7),
        ("TOPPADDING", (0, 1), (-1, -1), 6),
        ("BOTTOMPADDING", (0, 1), (-1, -1), 6),
        ("GRID", (0, 0), (-1, -1), 0.35, LINE),
    ]
    for row in range(1, len(data)):
        bg = row_bgs[row-1] if row_bgs and row-1 < len(row_bgs) else (CREAM if row % 2 == 0 else WHITE)
        commands.append(("BACKGROUND", (0, row), (-1, row), bg))
    table.setStyle(TableStyle(commands))
    return table


def kpi_row(items):
    cells = []
    for number, label in items:
        cells.append([p(number, "KpiNumber"), Spacer(1, 1.2*mm), p(label, "KpiLabel")])
    table = Table([cells], colWidths=[42*mm]*len(items), hAlign="LEFT")
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), CREAM),
        ("BOX", (0, 0), (-1, -1), 0.5, LINE),
        ("INNERGRID", (0, 0), (-1, -1), 0.5, WHITE),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("TOPPADDING", (0, 0), (-1, -1), 10),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 10),
        ("LEFTPADDING", (0, 0), (-1, -1), 5),
        ("RIGHTPADDING", (0, 0), (-1, -1), 5),
    ]))
    return table


def callout(title, body, accent=GOLD):
    t = Table([[p(title, "CalloutTitle")], [p(body, "CalloutBody")]], colWidths=[170*mm])
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, -1), colors.HexColor("#F8F5EE")),
        ("LINEBEFORE", (0, 0), (0, -1), 4, accent),
        ("LEFTPADDING", (0, 0), (-1, -1), 10),
        ("RIGHTPADDING", (0, 0), (-1, -1), 10),
        ("TOPPADDING", (0, 0), (-1, 0), 8),
        ("BOTTOMPADDING", (0, 0), (-1, 0), 2),
        ("TOPPADDING", (0, 1), (-1, 1), 2),
        ("BOTTOMPADDING", (0, 1), (-1, 1), 9),
    ]))
    return t


def draw_cover(canvas, doc):
    canvas.saveState()
    canvas.setFillColor(GREEN)
    canvas.rect(0, 0, PAGE_W, PAGE_H, fill=1, stroke=0)
    canvas.setFillColor(colors.HexColor("#214E42"))
    canvas.circle(PAGE_W-22*mm, PAGE_H-18*mm, 62*mm, fill=1, stroke=0)
    canvas.setFillColor(colors.HexColor("#0F352C"))
    canvas.circle(8*mm, 16*mm, 52*mm, fill=1, stroke=0)
    canvas.setFillColor(GOLD)
    canvas.rect(0, PAGE_H-8*mm, PAGE_W, 8*mm, fill=1, stroke=0)
    canvas.restoreState()


def draw_standard(canvas, doc):
    canvas.saveState()
    canvas.setFillColor(GREEN)
    canvas.rect(0, PAGE_H-12*mm, PAGE_W, 12*mm, fill=1, stroke=0)
    canvas.setFillColor(GOLD)
    canvas.rect(0, PAGE_H-13*mm, PAGE_W, 1*mm, fill=1, stroke=0)
    canvas.setFillColor(WHITE)
    canvas.setFont("Helvetica-Bold", 8)
    canvas.drawString(20*mm, PAGE_H-7.7*mm, "GET ESTIMATES - SEO & TECHNICAL REPORT")
    canvas.setFillColor(MUTED)
    canvas.setFont("Helvetica", 7.5)
    canvas.drawString(20*mm, 10*mm, "Prepared for project management - 31 August 2026")
    canvas.drawRightString(PAGE_W-20*mm, 10*mm, f"Page {doc.page}")
    canvas.setStrokeColor(LINE)
    canvas.line(20*mm, 14*mm, PAGE_W-20*mm, 14*mm)
    canvas.restoreState()


class ReportDocTemplate(BaseDocTemplate):
    def __init__(self, filename):
        super().__init__(filename, pagesize=A4, leftMargin=20*mm, rightMargin=20*mm,
                         topMargin=22*mm, bottomMargin=19*mm,
                         title="Get Estimates SEO and Technical Report",
                         author="Get Estimates")
        cover_frame = Frame(20*mm, 22*mm, PAGE_W-40*mm, PAGE_H-44*mm, id="cover", showBoundary=0)
        body_frame = Frame(20*mm, 19*mm, PAGE_W-40*mm, PAGE_H-41*mm, id="body", showBoundary=0)
        self.addPageTemplates([
            PageTemplate(id="Cover", frames=[cover_frame], onPage=draw_cover),
            PageTemplate(id="Body", frames=[body_frame], onPage=draw_standard),
        ])

    def afterPage(self):
        if self.page == 1:
            self.handle_nextPageTemplate("Body")


story = []

# Cover
if LOGO.exists():
    logo = Image(str(LOGO), width=57*mm, height=23*mm, kind="proportional")
    story.extend([Spacer(1, 10*mm), logo, Spacer(1, 32*mm)])
else:
    story.append(Spacer(1, 50*mm))
story.extend([
    p("PRODUCTION WEBSITE REVIEW", "CoverEyebrow"),
    p("SEO & Technical<br/>Completion Report", "CoverTitle"),
    p("Get Estimates - getestimates.pk", "CoverSub"),
    Spacer(1, 21*mm),
    Table([
        [p("Prepared for", "CoverMetaLabel"), p("Project Manager", "CoverMetaValue")],
        [p("Report date", "CoverMetaLabel"), p("31 August 2026", "CoverMetaValue")],
        [p("Release state", "CoverMetaLabel"), p("Live in production", "CoverMetaValue")],
        [p("Overall conclusion", "CoverMetaLabel"), p("On-page and core technical SEO completed", "CoverMetaValue")],
    ], colWidths=[38*mm, 93*mm], style=TableStyle([
        ("TEXTCOLOR", (0, 0), (-1, -1), WHITE),
        ("LINEBELOW", (0, 0), (-1, -1), 0.35, colors.HexColor("#55776D")),
        ("TOPPADDING", (0, 0), (-1, -1), 8),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 8),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
    ])),
    Spacer(1, 22*mm),
    p("This report separates implemented SEO work, verified production behavior, and external Google indexing or ranking outcomes.", "CoverSub"),
    PageBreak(),
])

# Executive summary
story.extend([
    section_title("01", "Executive summary"),
    callout(
        "Management conclusion",
        "Get Estimates now has a complete, production-deployed on-page SEO foundation and core technical SEO implementation. All active inspiration designs have indexable raw HTML snapshots, unique metadata, crawlable links and sitemap coverage. Unknown URLs return a genuine 404. GA4 is installed. Google indexing, rankings and organic lead outcomes remain monitoring activities rather than implementation defects.",
    ),
    Spacer(1, 7*mm),
    kpi_row([
        ("3,065", "Unique URLs in production sitemap"),
        ("3,018", "Indexable inspiration detail pages"),
        ("100", "Mobile Lighthouse SEO score"),
        ("91", "Desktop Lighthouse performance"),
    ]),
    Spacer(1, 8*mm),
    p("Overall status", "Subsection"),
])

summary_data = [
    [p("Workstream", "TableHead"), p("Status", "TableHead"), p("Management interpretation", "TableHead")],
    [p("On-page SEO", "TableBodyBold"), status("Complete"), p("Titles, descriptions, headings, content, internal links, image alt text and structured data are implemented and audited.", "TableBody")],
    [p("Technical SEO", "TableBodyBold"), status("Complete"), p("Crawler snapshots, canonicals, robots controls, sitemap, 404 handling, caching and deployment are live.", "TableBody")],
    [p("Analytics", "TableBodyBold"), status("Complete"), p("GA4 Measurement ID G-D97NGVLHKJ is installed with explicit SPA page-view tracking.", "TableBody")],
    [p("Search Console", "TableBodyBold"), status("Pending"), p("Property ownership, sitemap submission and issue validation require the authorized Google account.", "TableBody")],
    [p("Ranking and leads", "TableBodyBold"), status("Monitor"), p("Requires 7, 14 and 30-day Search Console and GA4 evidence after Google recrawls the release.", "TableBody")],
]
story.extend([
    styled_table(summary_data, [35*mm, 32*mm, 103*mm]),
    Spacer(1, 8*mm),
    p("Scope and evidence standard", "Subsection"),
    bullet("Source/build evidence: lint, production build and automated SEO audit."),
    bullet("Production evidence: raw HTTP headers and HTML, rendered browser DOM and Firebase release output."),
    bullet("Google outcome evidence: Search Console indexing, selected canonical and search performance - still external."),
    PageBreak(),
])

# On-page
story.extend([
    section_title("02", "On-page SEO completion"),
    p("The page-level SEO system is implemented across the homepage, static content, category routes and dynamic inspiration-detail pages. The audit checks uniqueness and crawler-visible output, not only React source code."),
])

onpage_rows = [
    ("Unique titles", "Complete", "Route-specific titles; detail pages include a stable design reference."),
    ("Meta descriptions", "Complete", "Clean, unique descriptions with substantive content thresholds."),
    ("Heading structure", "Complete", "Rendered and crawler-fallback H1 output verified on representative pages."),
    ("Canonical URLs", "Complete", "Self-canonicals use clean path-based detail URLs; legacy query URLs normalize."),
    ("Internal links", "Complete", "Gallery cards use crawlable anchor links; Lighthouse link-text deduction fixed."),
    ("Image alternative text", "Complete", "Gallery and category imagery uses descriptive alt text; no missing visible card alts."),
    ("Social metadata", "Complete", "Open Graph and Twitter title, description, URL and image metadata generated."),
    ("Structured data", "Complete", "WebPage/ItemPage, CreativeWork, BreadcrumbList and collection schemas; one JSON-LD block after render."),
    ("Thin content", "Complete", "Golden Ribbed Toilet received original planning content and is now indexable."),
    ("Privacy disclosure", "Complete", "Privacy Policy identifies Google Analytics 4 and Meta measurement."),
]
onpage_data = [[p("Control", "TableHead"), p("Status", "TableHead"), p("Evidence / implementation", "TableHead")]]
for name, stat, evidence in onpage_rows:
    onpage_data.append([p(name, "TableBodyBold"), status(stat), p(evidence, "TableBody")])
story.extend([
    styled_table(onpage_data, [38*mm, 31*mm, 101*mm]),
    Spacer(1, 7*mm),
    callout("Content quality rule", "An inspiration description must contain at least 80 meaningful plain-text characters to be indexable. The final production build reports all 3,018 active detail snapshots as indexable.", GREEN_2),
    PageBreak(),
])

# Technical SEO
story.extend([
    section_title("03", "Technical SEO completion"),
])
technical_rows = [
    ("Crawler HTML snapshots", "Complete", "46 static route snapshots plus 3,018 live detail snapshots generated at build time."),
    ("XML sitemap", "Complete", "3,065 unique production URLs; only indexable detail pages are included."),
    ("Robots controls", "Complete", "Index/follow defaults, noindex controls for invalid states and noindex custom 404."),
    ("HTTP 404 behavior", "Complete", "Broad SPA catch-all removed; unknown paths return HTTP 404 instead of homepage HTML."),
    ("Legacy URL handling", "Complete", "Legacy detail query URLs normalize to clean path URLs while retaining preview behavior."),
    ("HTML caching", "Complete", "Clean HTML routes use no-cache, no-store, must-revalidate."),
    ("Static asset caching", "Complete", "Hashed JavaScript and assets keep one-year immutable caching."),
    ("Sitemap caching", "Complete", "XML/TXT responses use a one-hour cache policy."),
    ("Security headers", "Complete", "HSTS, nosniff, strict referrer policy and permissions policy confirmed."),
    ("Automated refresh", "Complete", "Six-hour local refresh rebuilds live catalog, audits and deploys only website Hosting."),
]
technical_data = [[p("Control", "TableHead"), p("Status", "TableHead"), p("Production result", "TableHead")]]
for name, stat, evidence in technical_rows:
    technical_data.append([p(name, "TableBodyBold"), status(stat), p(evidence, "TableBody")])
story.extend([
    styled_table(technical_data, [39*mm, 31*mm, 100*mm]),
    Spacer(1, 7*mm),
    callout("Deployment boundary", "Firebase deployment output showed only hosting[get-estimates-website]. Functions, Firestore, Storage, admin, office-suite and QR Hosting were not deployed.", GREEN_2),
    PageBreak(),
])

# Validation
story.extend([
    section_title("04", "Production validation evidence"),
    p("The release was validated at both raw-response and rendered-DOM levels. This is important because JavaScript-only metadata can look correct in source but still fail for crawlers."),
    Spacer(1, 3*mm),
])
validation_data = [
    [p("Verification", "TableHead"), p("Observed result", "TableHead")],
    [p("Firebase release", "TableBodyBold"), p("3,193 files released to the get-estimates-website Hosting site.", "TableBody")],
    [p("Homepage", "TableBodyBold"), p("HTTP 200; HTML no-cache policy; production canonical and metadata present.", "TableBody")],
    [p("Representative detail", "TableBodyBold"), p("Golden Ribbed Toilet returned HTTP 200, self-canonical, index/follow, unique title and original description.", "TableBody")],
    [p("Unknown URL", "TableBodyBold"), p("HTTP 404 with branded Page Not Found content, meta noindex and X-Robots-Tag noindex.", "TableBody")],
    [p("Sitemap", "TableBodyBold"), p("HTTP 200; 3,065 URL entries; repaired design included.", "TableBody")],
    [p("Rendered detail DOM", "TableBodyBold"), p("Expected H1, canonical, full description and exactly one JSON-LD script block.", "TableBody")],
    [p("Rendered gallery", "TableBodyBold"), p("18 visible crawlable detail links in the initial loaded set; zero missing card image alt values.", "TableBody")],
    [p("GA4 production source", "TableBodyBold"), p("Async gtag.js, G-D97NGVLHKJ, disabled automatic page view and explicit SPA page_view code confirmed.", "TableBody")],
]
story.extend([
    styled_table(validation_data, [49*mm, 121*mm]),
    Spacer(1, 8*mm),
    p("Automated quality gates", "Subsection"),
    kpi_row([
        ("PASS", "ESLint"),
        ("PASS", "Vite production build"),
        ("PASS", "SEO audit"),
        ("PASS", "Firebase Hosting release"),
    ]),
    Spacer(1, 8*mm),
    callout("Latest audit statement", "SEO audit passed for 47 static routes and 3,018 indexable inspiration details, checking all 3,018 detail snapshots.", GOLD),
    PageBreak(),
])

# Performance
story.extend([
    section_title("05", "Performance and Core Web Vitals review"),
    p("Lighthouse was run directly against production to avoid public PageSpeed API quota limitations. Lab results are diagnostic; field Core Web Vitals require real-user data over time."),
    Spacer(1, 4*mm),
    p("Desktop production result", "Subsection"),
    ScoreBar("Performance", 91, "91 / 100", GREEN_2),
    ScoreBar("SEO", 100, "100 / 100", GREEN_2),
    Spacer(1, 4*mm),
])

perf_data = [
    [p("Metric", "TableHead"), p("Desktop", "TableHead"), p("Mobile lab range", "TableHead"), p("Interpretation", "TableHead")],
    [p("LCP", "TableBodyBold"), p("1.2 s", "TableBody"), p("4.4-6.1 s", "TableBody"), p("Desktop passes. Mobile remains the main optimization opportunity.", "TableBody")],
    [p("CLS", "TableBodyBold"), p("0.009", "TableBody"), p("0.075-0.087", "TableBody"), p("Good visual stability in tested lab runs.", "TableBody")],
    [p("TBT", "TableBodyBold"), p("0 ms", "TableBody"), p("80 ms stable; 990 ms challenged", "TableBody"), p("Cloudflare challenge injection caused run-to-run variance.", "TableBody")],
    [p("SEO score", "TableBodyBold"), p("92 before final link fix", "TableBody"), p("100 after final link fix", "TableBody"), p("The remaining Lighthouse SEO deduction was resolved.", "TableBody")],
]
story.extend([
    styled_table(perf_data, [27*mm, 30*mm, 43*mm, 70*mm]),
    Spacer(1, 8*mm),
    p("Optimization delivered", "Subsection"),
    bullet("Removed the mobile hero title entrance delay affecting the LCP element."),
    bullet("Loaded Google font CSS without blocking first paint."),
    bullet("Lazy-loaded far-below-the-fold featured slideshow images."),
    bullet("Replaced a 2.35 MB decorative background with an existing optimized thumbnail."),
    Spacer(1, 4*mm),
    callout("Management note", "Mobile LCP is not an indexing blocker, but it can affect user experience and search competitiveness. Treat it as the next performance improvement stream, with field data as the decision source.", AMBER),
    PageBreak(),
])

# Analytics and Google
story.extend([
    section_title("06", "Analytics, Search Console and outcome tracking"),
    p("Implementation work is complete for GA4. Google Search Console and ranking outcomes depend on property access, submission and Google's recrawl schedule."),
])
analytics_data = [
    [p("Area", "TableHead"), p("Current state", "TableHead"), p("Next proof required", "TableHead")],
    [p("GA4 web stream", "TableBodyBold"), p("Installed: G-D97NGVLHKJ", "TableBody"), p("Confirm first page_view in Realtime; allow up to 48 hours for standard reports.", "TableBody")],
    [p("SPA navigation", "TableBodyBold"), p("Explicit deduplicated page_view events", "TableBody"), p("Check page paths in Realtime/DebugView during normal visits.", "TableBody")],
    [p("Search Console property", "TableBodyBold"), p("External account action required", "TableBody"), p("Verify ownership using an authorized Google account.", "TableBody")],
    [p("Sitemap submission", "TableBodyBold"), p("Production sitemap ready", "TableBody"), p("Submit https://getestimates.pk/sitemap.xml in Search Console.", "TableBody")],
    [p("Canonical validation", "TableBodyBold"), p("Production fix verified", "TableBody"), p("Validate the prior duplicate-canonical issue and inspect representative URLs.", "TableBody")],
    [p("Indexing and rankings", "TableBodyBold"), p("Not yet evidence-backed", "TableBody"), p("Track valid indexed pages, impressions, clicks, position and organic leads.", "TableBody")],
]
story.extend([
    styled_table(analytics_data, [37*mm, 55*mm, 78*mm]),
    Spacer(1, 8*mm),
    callout("Critical distinction", "A successful build and deployment prove technical readiness. They do not prove that Google has indexed every page, chosen the intended canonical, improved rankings or generated leads.", GOLD),
    PageBreak(),
])

# Roadmap
story.extend([
    section_title("07", "Recommended 7/14/30-day management plan"),
])
roadmap = [
    [p("Timing", "TableHead"), p("Owner", "TableHead"), p("Required action", "TableHead"), p("Success measure", "TableHead")],
    [p("Day 0-2", "TableBodyBold"), p("SEO / Project Manager", "TableBody"), p("Verify Search Console property, submit sitemap, inspect homepage, gallery, category and detail URLs, then request validation for prior canonical issue.", "TableBody"), p("Sitemap accepted; live tests show correct canonical and index eligibility.", "TableBody")],
    [p("Day 0-2", "TableBodyBold"), p("Analytics Owner", "TableBody"), p("Confirm GA4 Realtime page_view events and exclude known internal/test traffic where appropriate.", "TableBody"), p("Realtime receives production page paths; no obvious duplication.", "TableBody")],
    [p("Day 7", "TableBodyBold"), p("SEO Lead", "TableBody"), p("Review crawl activity, discovered/indexed counts, canonical status and initial impressions by page type.", "TableBody"), p("No new soft-404 or duplicate-canonical pattern; discovery increasing.", "TableBody")],
    [p("Day 14", "TableBodyBold"), p("SEO + Content", "TableBody"), p("Identify pages with impressions and positions 4-20; improve copy, intent matching and internal links without doorway-page duplication.", "TableBody"), p("Priority page list and improvement backlog approved.", "TableBody")],
    [p("Day 30", "TableBodyBold"), p("Project Manager", "TableBody"), p("Compare organic impressions, clicks, CTR, engagement and lead events against the post-release baseline.", "TableBody"), p("Evidence-based decision on content expansion and mobile LCP investment.", "TableBody")],
]
story.extend([
    styled_table(roadmap, [23*mm, 35*mm, 74*mm, 38*mm]),
    Spacer(1, 8*mm),
    p("Priority backlog", "Subsection"),
    bullet("P1 - Complete Search Console ownership, sitemap submission and canonical validation."),
    bullet("P1 - Confirm GA4 Realtime events and define organic lead conversion events."),
    bullet("P2 - Improve mobile LCP using field data, critical CSS and initial-bundle prioritization."),
    bullet("P2 - Confirm the repository service-account secret before relying on the GitHub-hosted refresh workflow."),
    bullet("P3 - Review high-impression pages every two weeks and refresh content based on search intent."),
    Spacer(1, 6*mm),
    callout("Final project status", "On-page SEO: complete. Core technical SEO: complete and live. Analytics: installed. Search Console validation, Google indexing, ranking and lead outcomes: monitoring and external-account actions remain.", GREEN_2),
    PageBreak(),
])

# Appendix
story.extend([
    section_title("08", "Appendix - tested production endpoints"),
])
appendix_data = [
    [p("Endpoint", "TableHead"), p("Expected", "TableHead"), p("Purpose", "TableHead")],
    [p("https://getestimates.pk/", "TableBody"), p("200", "TableBodyBold"), p("Homepage metadata, caching, rendered heading and GA4 tag.", "TableBody")],
    [p("https://getestimates.pk/sitemap.xml", "TableBody"), p("200", "TableBodyBold"), p("3,065 unique indexable URLs.", "TableBody")],
    [p("https://getestimates.pk/inspiration-gallery/", "TableBody"), p("200", "TableBodyBold"), p("Gallery canonical, crawlable cards and image alt text.", "TableBody")],
    [p("https://getestimates.pk/inspiration-gallery/details/1nt70QyJCvqkGenKvPf8/", "TableBody"), p("200", "TableBodyBold"), p("Previously thin design; now indexable with original content.", "TableBody")],
    [p("https://getestimates.pk/this-url-must-not-exist-seo-404-check/", "TableBody"), p("404", "TableBodyBold"), p("Real custom 404 and noindex response.", "TableBody")],
]
story.extend([
    styled_table(appendix_data, [91*mm, 20*mm, 59*mm]),
    Spacer(1, 9*mm),
    p("Key release commands", "Subsection"),
    callout(
        "Build and release boundary",
        "Website verification used npm run lint and npm run build from apps/website. Production deployment used npx firebase-tools deploy --only hosting:website --project get-estimates-pk from the repository root.",
        GOLD,
    ),
    Spacer(1, 9*mm),
    p("Report limitations", "Subsection"),
    bullet("Lighthouse values are point-in-time lab measurements and can vary with network, CPU and Cloudflare challenge behavior."),
    bullet("The report does not claim Google rankings, index coverage or leads without Search Console and GA4 outcome data."),
    bullet("The public GA4 Measurement ID is not a secret; no private credential is included in the website or this report."),
    Spacer(1, 14*mm),
    HRFlowable(width="100%", thickness=0.8, color=LINE),
    Spacer(1, 5*mm),
    p("Prepared from production deployment evidence and the completed Get Estimates website SEO audit on 31 August 2026.", "SmallGE"),
])


doc = ReportDocTemplate(str(OUTPUT))
doc.build(story)
print(OUTPUT)
