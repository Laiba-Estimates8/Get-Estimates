from pathlib import Path

from docx import Document
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.shared import Inches, Pt

import build_offpage_14day_plan as base


ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "output" / "documents" / "Get-Estimates-Off-Page-SEO-Compressed-Day-1-2026-09-01.docx"
LOGO = ROOT / "apps" / "website" / "public" / "get-estimates-logo.png"


doc = Document()
sec = doc.sections[0]
sec.page_width, sec.page_height = Inches(8.5), Inches(11)
sec.top_margin = sec.bottom_margin = sec.left_margin = sec.right_margin = Inches(0.82)
sec.header_distance = sec.footer_distance = Inches(0.3)

doc.styles["Normal"].font.name = "Aptos"
doc.styles["Normal"].font.size = Pt(10.5)
for name in ("Heading 1", "Heading 2", "Heading 3"):
    doc.styles[name].font.name = "Aptos Display"

header = sec.header
ht = header.add_table(rows=1, cols=2, width=Inches(6.8))
ht.alignment = WD_TABLE_ALIGNMENT.CENTER
base.repeat_header(ht.rows[0])
base.set_widths(ht, [4200, 5300])
left, right = ht.rows[0].cells
if LOGO.exists():
    shape = left.paragraphs[0].add_run().add_picture(str(LOGO), width=Inches(0.76))
    base.add_logo_alt(shape, "Get Estimates logo")
right.paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.RIGHT
base.set_run(right.paragraphs[0].add_run("OFF-PAGE SEO  |  DAILY VERIFICATION"), size=8, bold=True, color=base.GREEN)
base.table_borders(ht, color=base.WHITE, size=0)

footer = sec.footer.paragraphs[0]
footer.alignment = WD_ALIGN_PARAGRAPH.CENTER
base.set_run(footer.add_run("Get Estimates  •  Compressed Day 1  •  1 September 2026  •  Page "), size=8, color=base.MUTED)
base.add_page_field(footer)


def title(number, text, subtitle=None):
    if number != "01":
        doc.add_page_break()
    base.add_p(doc, f"{number}  {text}", style="Heading 1")
    if subtitle:
        base.add_p(doc, subtitle, size=9.4, color=base.MUTED, italic=True, after=8)


title("01", "Compressed Day 1 - Execution & Verification Report")
base.add_p(doc, "Campaign activated today", size=14, bold=True, color=base.GOLD, after=3)
base.add_p(doc, "Report date: 1 September 2026  |  Campaign window: 1–14 September 2026", size=10, color=base.MUTED, after=13)
base.add_callout(
    doc,
    "TODAY'S RESULT",
    "Compressed Day 1 team-controlled level par Complete hai. Existing evidence consolidate ki gayi, baseline freeze hua, priority landing pages aur hold/excluded pages classify hui, audiences define hue, access/approval register aur responsibility controls tayyar hue. Koi third-party message, post, form, citation ya profile edit send nahi ki gayi.",
    fill=base.CREAM,
    accent=base.GOLD,
)
base.add_p(doc, "Completion scorecard", style="Heading 2")
base.add_table(doc, ["Day 1 requirement", "Result", "Evidence"], [
    ("Prior evidence consolidated", "Complete", "Original Days 1/2/5 retained; Day 3 skipped; Day 4 monitoring."),
    ("Baseline frozen", "Complete", "Public-search sample, sitemap evidence and prior report boundaries recorded."),
    ("Target pages classified", "Complete", "Tier A, Tier B and Hold queues defined."),
    ("Audiences and exclusions", "Complete", "Five audience groups and explicit quality exclusions documented."),
    ("Access / approvals", "Complete", "Owner and next action assigned for each missing external dependency."),
    ("Evidence workspace", "Complete", "Dated campaign README and register saved under output/seo/off-page/."),
], [3250, 1500, 4750], font_size=8.1)
base.add_callout(doc, "STATUS BOUNDARY", "Aaj ka setup complete hai; backlinks, outreach delivery, responses, traffic aur rankings ka koi naya outcome claim nahi kiya gaya.")

title("02", "Baseline Frozen", "Prior campaign evidence remains intact and is not relabelled.")
base.add_p(doc, "Existing campaign position", style="Heading 2")
base.add_table(doc, ["Existing item", "Frozen status", "Control"], [
    ("Original Plan Day 1", "Complete", "Evidence retained; not repeated."),
    ("Original Plan Day 2", "Complete", "Outputs retained as campaign inputs."),
    ("Original Plan Day 3", "Permanently Blocked / Skipped", "Cannot be marked complete without new user direction."),
    ("Original Plan Day 4", "Monitoring / Blocked", "Needs authenticated Search Console and GA4 evidence."),
    ("Original Plan Day 5", "Complete", "Second-asset research retained."),
], [2500, 2700, 4300], font_size=8.2)
base.add_p(doc, "Public baseline checked today", style="Heading 2")
base.add_table(doc, ["Evidence", "Observation", "Classification"], [
    ("Homepage", "Public search result visible; crawler date reported as two days earlier.", "Verified public-discovery sample"),
    ("Main Gate page", "Direct fetch returned the page's SEO title today.", "Verified live target"),
    ("Entrance Door page", "Direct fetch returned the page's SEO title today.", "Verified live target"),
    ("Room Door page", "Public result visible; crawler date reported as two days earlier.", "Verified public-discovery sample"),
    ("Planning Checklist", "Earlier dated report retained; current web fetch was not reproduced.", "Reverify before outreach"),
    ("Sampled empty routes", "Bedroom, wardrobe/panel and ceiling results showed 'No designs found'.", "Hold from outreach"),
], [2250, 4750, 2500], font_size=7.9)
base.add_callout(doc, "MEASUREMENT LIMIT", "Search Console aur GA4 setup/ownership ki pehle di gayi evidence retain hai, lekin is run mein authenticated export available nahi tha; current clicks, impressions, traffic ya conversions verify nahi hue.", fill=base.CREAM, accent=base.AMBER)

title("03", "Target Pages & Audience Map")
base.add_p(doc, "Priority landing-page queue", style="Heading 2")
base.add_table(doc, ["Tier", "Landing page", "Role / decision"], [
    ("A", "/resources/home-project-planning-checklist/", "Primary linkable resource; reverify immediately before outreach."),
    ("A", "/inspiration-gallery/doors-gate/main-gate/", "Live commercial guide for gate-related opportunities."),
    ("A", "/inspiration-gallery/doors-gate/room-door/", "Public-discovery verified commercial guide."),
    ("A", "/inspiration-gallery/doors-gate/entrance-door/", "Live commercial guide for entrance-door opportunities."),
    ("A", "/", "Brand/entity and product overview for company citations."),
    ("B", "Windows, railings, safety grills, ceilings and wardrobe hubs", "Use only after live content and design-population QA."),
    ("HOLD", "Empty/thin routes, filters, previews, admin, legal and account pages", "Not suitable for link acquisition."),
], [900, 4050, 4550], font_size=7.85)
base.add_p(doc, "Prospect Wave A audience groups", style="Heading 2")
for item in (
    "Pakistan property, construction and homeowner-help publishers - practical quotation-planning resources.",
    "Architecture and interior-design media - category guides, design planning and expert contributions.",
    "Fabricator, contractor and building-material organizations - standardized client-brief resources.",
    "Local business and professional entities - accurate branded citations, not link-only directories.",
    "Relevant resource pages and editorial newsletters - checklist or estimate-preparation value for readers.",
):
    base.add_bullet(doc, item)
base.add_callout(doc, "EXCLUSION RULE", "Low-quality directories, paid followed links, automated mass submissions, PBNs, fake reviews, irrelevant sites aur keyword-stuffed anchor requests reject honge.")

title("04", "Access, Approval & Responsibility Register")
base.add_p(doc, "External dependency register", style="Heading 2")
base.add_table(doc, ["Requirement", "Current status", "Owner / next action"], [
    ("Business sender mailbox", "Not evidenced for this run", "Project manager approves mailbox, sender name and signature."),
    ("LinkedIn publishing", "Public profile known; not authorized", "Project manager approves the exact post and account."),
    ("Search Console", "Ownership previously shown; export unavailable", "Analytics owner supplies dated export or authenticated access."),
    ("GA4", "Measurement ID supplied; report unavailable", "Analytics owner supplies Acquisition/conversion export."),
    ("Publisher/profile accounts", "Not available", "Use manual instructions until explicitly authorized."),
    ("Official business details", "Public details observed", "Project manager approves reuse in external profiles."),
], [2600, 3150, 3750], font_size=8.05)
base.add_p(doc, "Responsibility matrix", style="Heading 2")
base.add_table(doc, ["Role", "Accountability"], [
    ("SEO operator", "Research, qualification, tracker hygiene, evidence verification and daily reporting."),
    ("Project manager", "Approvals, priorities, sender identity, claims and escalation decisions."),
    ("Content / website owner", "Landing-page quality, resource publishing and destination corrections."),
    ("Analytics owner", "Search Console and GA4 exports, metric definitions and date ranges."),
    ("Authorized account owner", "Actual external posts, sends, submissions and profile changes."),
], [2600, 6900], font_size=8.3)
base.add_callout(doc, "SEND CONTROL", "Draft Prepared tab tak rahega jab tak approved account aur explicit authorization na ho. Sent status sirf receipt, timestamp ya platform message ID ke saath milega.", fill=base.CREAM, accent=base.GOLD)

title("05", "Evidence Index & Day 2 Handoff")
base.add_p(doc, "Evidence created today", style="Heading 2")
base.add_table(doc, ["Artifact", "Purpose", "Status"], [
    ("14-day master plan", "Updated to start today, 1 September, and close 14 September.", "Complete"),
    ("Dated campaign README", "Day 1 scope, deliverables and evidence boundary.", "Complete"),
    ("Campaign register", "Baseline, target-page queue, access register and status vocabulary.", "Complete"),
    ("Daily verification report", "Manager-ready Day 1 evidence and handoff.", "Complete"),
], [2700, 5150, 1650], font_size=8.2)
base.add_p(doc, "Compressed Day 2 - 2 September 2026", style="Heading 2")
base.add_callout(doc, "NEXT OBJECTIVE", "Prospect Wave A mein 30–40 relevant editorial, resource, trade, home-design, construction aur Pakistan-local opportunities research aur score karni hain.")
for item in (
    "Har prospect ka live URL, audience fit, relevant page, opportunity type aur contact path record karna.",
    "Duplicate, irrelevant, paid-link, low-quality aur empty-site opportunities reject karna.",
    "Tier A landing page ke saath exact outreach angle map karna; generic mass-copy nahi.",
    "Kisi ko contact nahi karna jab tak sender authorization aur account access confirm na ho.",
):
    base.add_bullet(doc, item)
base.add_p(doc, "Cumulative compressed-plan status", style="Heading 2")
base.add_table(doc, ["Measure", "Count / status"], [
    ("Compressed days processed", "1 of 14"),
    ("Compressed days complete", "1"),
    ("Remaining compressed days", "13"),
    ("Next day", "Compressed Day 2 - Prospect Wave A"),
    ("External actions today", "0 sent / 0 submitted / 0 published"),
], [4050, 5450], font_size=8.6)
base.add_callout(doc, "MANAGER SUMMARY", "Campaign aaj officially activate ho gaya. Day 1 ke tamam controllable setup deliverables complete hain. Day 2 research kal 8:30 AM run par start hogi, jabke external actions approval-dependent rahengi.", fill=base.CREAM, accent=base.GOLD)

props = doc.core_properties
props.title = "Get Estimates - Off-Page SEO Compressed Day 1 Report"
props.subject = "Campaign activation, baseline, target pages, approvals and Day 2 handoff"
props.author = "Get Estimates"
props.keywords = "Get Estimates, off-page SEO, Day 1, baseline, evidence, outreach"
props.comments = "No external outreach or submission was performed."

OUT.parent.mkdir(parents=True, exist_ok=True)
doc.save(OUT)
print(OUT)
