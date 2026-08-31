from pathlib import Path
import runpy

from docx.shared import Pt


ROOT = Path(__file__).resolve().parents[2]
BASE_SCRIPT = ROOT / "tmp" / "docs" / "build_offpage_daily_2026_08_31.py"
OUT = ROOT / "output" / "documents" / "Get-Estimates-Off-Page-SEO-Day-2-Complete-2026-08-31.docx"

ctx = runpy.run_path(str(BASE_SCRIPT))
doc = ctx["doc"]
add_para = ctx["add_para"]
add_bullet = ctx["add_bullet"]
add_callout = ctx["add_callout"]
add_table = ctx["add_table"]
page_break = ctx["page_break"]
set_run = ctx["set_run"]
GREEN = ctx["GREEN"]
GREEN_2 = ctx["GREEN_2"]
CREAM = ctx["CREAM"]
GOLD = ctx["GOLD"]
INK = ctx["INK"]


def replace_cell(cell, text, *, bold=False, color=INK, size=8.8):
    cell.text = ""
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(0)
    p.paragraph_format.line_spacing = 1.1
    set_run(p.add_run(text), size=size, bold=bold, color=color)


for table in doc.tables:
    for row in table.rows:
        if row.cells and row.cells[0].text.strip() == "Day 2 - production and partners":
            replace_cell(row.cells[1], "Complete", bold=True, color=GREEN)
            replace_cell(row.cells[2], "Live linkable asset, promotion pack, citation audit and 20-recipient partner wave completed")
            replace_cell(row.cells[3], "Production HTTP 200, canonical/H1/sitemap checks, public sources and reviewed drafts")

replacement_text = {
    "The campaign is operationally ready for authorized outreach. The fastest next action is to approve the first linkable asset concept and the five A-tier messages, then send them from an owned Get Estimates mailbox. A sent email is outreach, not a backlink; a backlink becomes verified only after the source page is live and checked.":
        "The Day 2 linkable asset is live and the 20-recipient partner wave is prepared. The next action is Day 3 sending from an owned Get Estimates mailbox. A sent email is outreach, not a backlink; a backlink becomes verified only after the source page is live and checked.",
    "Prepared three asset/pitch angles and five personalized outreach drafts.":
        "Published the first asset and prepared 20 recipient-specific partner drafts plus five detailed editorial messages.",
}

for paragraph in doc.paragraphs:
    original = paragraph.text
    if original in replacement_text:
        paragraph.clear()
        set_run(paragraph.add_run(replacement_text[original]), size=10.5)
    if original == "First-wave message 4 - Zameen Blog":
        paragraph.paragraph_format.page_break_before = True
    if original in {
        "03 Qualified opportunity database - continued",
        "First-wave message 2 - Pakistan Construction & Quarry",
    }:
        paragraph.paragraph_format.space_before = Pt(30)
    if original == "03 Qualified opportunity database - continued":
        guard = paragraph.insert_paragraph_before()
        guard.paragraph_format.space_after = Pt(8)
        set_run(guard.add_run(" "), size=3, color=ctx["WHITE"])

for table in doc.tables:
    for row in table.rows:
        for cell in row.cells:
            for paragraph in cell.paragraphs:
                original = paragraph.text
                if original in replacement_text:
                    paragraph.clear()
                    set_run(paragraph.add_run(replacement_text[original]), size=10)

page_break(doc)
add_para(doc, "07 Day 2 completion result", style="Heading 1")
add_callout(
    doc,
    "Day 2 is complete",
    "All team-controlled production, promotion preparation, citation/reclamation research and partner-wave preparation are complete. The linkable asset is live. Twenty recipient-specific partner pitches are ready. Sending remains a Day 3 external action and is not represented as completed without sent-mail or form-receipt evidence.",
)
add_para(doc, "Acceptance checklist", style="Heading 2")
add_table(doc, ["Day 2 requirement", "Evidence", "Status"], [
    ["Publish/finalize a source-transparent asset", "Live printable homeowner planning checklist with methodology and professional-review limitation", "Verified"],
    ["Confirm URL, title, share image and tracking", "Canonical URL, metadata, existing branded share image and UTM convention recorded", "Complete"],
    ["Audit core citations", "LinkedIn, Apple App Store, APKPure and AppBrain records checked", "Complete"],
    ["Find unlinked mentions/outdated URLs", "Exact-domain, company-name and app-package public-search sample completed", "Complete"],
    ["Prepare partner activation wave", "20 recipient-specific subjects, angles, contacts and CTAs reviewed", "Complete"],
    ["Send partner messages", "Requires authorized mailbox or form submission receipts", "Day 3 / blocked"],
], [3100, 4560, 1700], small=True)

add_para(doc, "Production resource verification", style="Heading 2")
add_table(doc, ["Check", "Verified evidence", "Result"], [
    ["Production URL", "https://getestimates.pk/resources/home-project-planning-checklist/", "HTTP 200"],
    ["Canonical", "Self-references the production resource URL", "Verified"],
    ["Raw content", "Home Project Planning Checklist for Pakistan H1 appears in raw HTML", "Verified"],
    ["Sitemap", "Production sitemap contains the exact resource URL", "Verified"],
    ["SEO build", "48 static routes + 3,018 indexable detail routes audited", "Passed"],
    ["Deployment scope", "Firebase Hosting target get-estimates-website only; 3,194 files", "Released"],
], [2200, 5200, 1960], small=True)

page_break(doc)
add_para(doc, "08 Promotion and measurement package", style="Heading 1")
add_para(doc, "Editorial positioning", style="Heading 2")
add_callout(doc, "Primary pitch", "A free Pakistan-focused homeowner checklist that helps people document measurements, site conditions, materials, installation scope and quotation assumptions before approaching architects, contractors or fabricators. It is educational, printable and transparent about professional-review limits.")
add_table(doc, ["Promotion field", "Approved value"], [
    ["Resource title", "Home Project Planning Checklist for Pakistan"],
    ["Canonical URL", "https://getestimates.pk/resources/home-project-planning-checklist/"],
    ["Share description", "A printable six-step brief and quote-comparison checklist for Pakistani homeowners."],
    ["Share image", "https://getestimates.pk/home-space-designer.jpg"],
    ["Primary audience", "Property, architecture, construction, fabricator, supplier and homeowner publishers"],
    ["Primary CTA", "Review, reference or adapt the checklist for the publication's audience"],
], [2500, 6860])

add_para(doc, "UTM convention", style="Heading 2")
add_table(doc, ["Parameter", "Rule", "Example"], [
    ["utm_source", "Lowercase publisher or partner name", "ada_magazine"],
    ["utm_medium", "Channel used", "email_outreach"],
    ["utm_campaign", "Stable campaign identifier", "home_project_checklist_2026"],
    ["utm_content", "Message or placement variant", "editorial_pitch_01"],
], [1900, 3250, 4210])
add_callout(doc, "Example tracked URL", "https://getestimates.pk/resources/home-project-planning-checklist/?utm_source=ada_magazine&utm_medium=email_outreach&utm_campaign=home_project_checklist_2026&utm_content=editorial_pitch_01", fill=CREAM, accent=GOLD)

page_break(doc)
add_para(doc, "09 Citation and reclamation audit", style="Heading 1")
add_para(doc, "Public records verified", style="Heading 2")
add_table(doc, ["Record", "Evidence URL", "Finding", "Action"], [
    ["LinkedIn company", "https://pk.linkedin.com/company/get-estimates", "Official company profile links to getestimates.pk", "Retain and use for asset amplification"],
    ["Apple App Store", "https://apps.apple.com/ca/app/get-estimates/id6768656026", "Developer and current app description present", "Keep privacy and website links aligned"],
    ["APKPure", "https://apkpure.net/get-estimates/app.getestimates.hw", "Third-party app record names company and package", "Monitor; do not treat as controlled profile"],
    ["AppBrain", "https://www.appbrain.com/app/get-estimates/app.getestimates.hw", "Third-party record includes site email but showed older version in sample", "Recheck after store propagation"],
], [1700, 3100, 2700, 1860], small=True)

add_para(doc, "Reclamation findings", style="Heading 2")
for item in (
    "The official LinkedIn company profile is a verified branded citation and links to the website.",
    "Apple's app record is a verified entity citation; regional storefront URLs are duplicates of the same app entity, not separate link wins.",
    "APKPure and AppBrain are independent discovery records. They should be monitored for accuracy, not promoted as editorial endorsements.",
    "AppBrain showed an older app version than the current App Store result during the sample; allow platform propagation before requesting correction.",
    "No clearly broken Get Estimates backlink or obsolete Get Estimates domain was surfaced in the sampled exact-domain and package-name queries.",
):
    add_bullet(doc, item)
add_callout(doc, "Evidence boundary", "This is a reproducible public-search sample, not a complete backlink index. Search Console Links remains the authoritative first-party source for Google-known links.", fill=CREAM, accent=GOLD)

partner_rows_1 = [
    ["IAP", "Clearer homeowner briefs for possible IAP education", "Architect-reviewed checklist or webinar", "info@iap.com.pk"],
    ["ABAD", "A homeowner scope checklist for builder education", "Member resource or joint guidance", "info@abad.com.pk"],
    ["CAP", "Reducing scope ambiguity before contractor quotations", "Contractor education contribution", "info@cappak.org"],
    ["PCATP", "Public guidance before engaging architects", "Review/signpost the checklist", "Public contact route"],
    ["APFMA", "Furniture and wardrobe brief-quality checklist", "Member expert contribution", "Member directory route"],
    ["D2C Pakistan", "A practical homeowner-planning resource", "Partner listing or co-authored guide", "Join as Partner route"],
    ["Banjaiga", "Estimate-ready information for provider matching", "Ecosystem collaboration", "Public contact route"],
    ["Home Studio Interiors", "Kitchen and wardrobe brief checklist", "Expert quote or case example", "info@homestudiointeriors.pk"],
    ["MS Interiors", "Interior project scope before quotation", "Expert review or case study", "hello@msinteriorspk.com"],
    ["Houseology", "Design-build briefs homeowners can compare", "Professional feedback or joint post", "Contact form"],
]

page_break(doc)
add_para(doc, "10 Partner activation wave - 1 of 2", style="Heading 1")
add_para(doc, "Each draft uses the live checklist URL and asks for a useful collaboration, not a guaranteed backlink.")
add_table(doc, ["Target", "Personalized subject", "Offer / CTA", "Recipient"], partner_rows_1, [1450, 3300, 2830, 1780], small=True)
add_callout(doc, "Shared body structure", "Introduce Get Estimates in one sentence; explain why the live checklist fits the recipient's audience; offer an expert-reviewed adaptation, webinar, member resource, case example or editorial contribution; share the tracked resource URL; ask one clear question; do not request anchor text or promise reciprocal links.")

partner_rows_2 = [
    ["Inspirations.pk", "A materials-choice checklist for homeowners", "Supplier input or resource share", "info@inspirations.pk"],
    ["Home Decor Pakistan", "Room-planning checklist for decor buyers", "Sizing guidance collaboration", "support@homedecorpakistan.com"],
    ["ADA Magazine", "A practical planning resource for design readers", "Editorial review or expert contribution", "editor@adapk.com"],
    ["Pakistan Construction & Quarry", "Homeowner estimate-readiness resource", "Construction brief or commentary", "marketing@pcq.com.pk"],
    ["Engineering Post", "ConTech checklist for clearer small projects", "Technology feature or expert quote", "info@enggpost.com"],
    ["Archi Times", "Helping clients prepare better architecture briefs", "Original contributor article", "architimes@gmail.com"],
    ["Zameen Blog", "Printable checklist before renovation quotes", "Original homeowner guide", "blog@zameen.com"],
    ["Graana Blog", "A six-step renovation brief for homeowners", "Adapted property-education article", "Public contact route"],
    ["ProPakistani", "Pakistan ConTech resource for transparent quotes", "Startup/resource feature", "Contact form"],
    ["Profit", "Reducing information gaps in small construction", "Business/market commentary", "profit@pakistantoday.com.pk"],
]

page_break(doc)
add_para(doc, "10 Partner activation wave - 2 of 2", style="Heading 1")
add_table(doc, ["Target", "Personalized subject", "Offer / CTA", "Recipient"], partner_rows_2, [1450, 3300, 2830, 1780], small=True)
add_para(doc, "Pre-send verification", style="Heading 2")
for item in (
    "Open the recipient's current contact page immediately before sending.",
    "Use an owned Get Estimates mailbox with an accountable human sender name.",
    "Apply the recipient-specific UTM source and unique content value.",
    "Record timestamp, recipient, subject, message version and delivery status.",
    "Count no backlink until a live publisher URL is opened and its destination and rel attributes are checked.",
):
    add_bullet(doc, item)

add_para(doc, "Day 2 final verification", style="Heading 2")
add_table(doc, ["Control", "Final result"], [
    ["Linkable asset", "Published and production-verified"],
    ["Promotion package", "Complete with tracked URL convention"],
    ["Citation audit", "Four public records verified"],
    ["Reclamation sample", "Completed; one version-lag monitoring item"],
    ["Partner wave", "20 personalized recipients prepared"],
    ["Messages sent", "Zero claimed; Day 3 requires authorized sender evidence"],
    ["New backlinks", "Zero claimed; publisher outcome remains monitoring"],
], [3400, 5960])
add_callout(doc, "Management close", "Day 2 is complete. Day 3 begins when the 20-recipient wave is sent from an authorized Get Estimates mailbox and each delivery result is recorded. Publication, backlinks, referral visits and rankings remain third-party or Google-controlled outcomes.")

for table in doc.tables:
    for row in table.rows:
        tr_pr = row._tr.get_or_add_trPr()
        if tr_pr.find(ctx["qn"]("w:cantSplit")) is None:
            tr_pr.append(ctx["OxmlElement"]("w:cantSplit"))

doc.core_properties.title = "Get Estimates - Off-Page SEO Day 2 Completion and Verification Report"
doc.core_properties.subject = "Day 2 off-page SEO execution, live asset, citations and partner activation"
doc.core_properties.author = "Get Estimates"
doc.core_properties.keywords = "off-page SEO, Day 2, linkable asset, citations, partner outreach, verification"
OUT.parent.mkdir(parents=True, exist_ok=True)
doc.save(OUT)
print(OUT)
