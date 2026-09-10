from pathlib import Path


SOURCE = Path(r"C:\Users\laiba\OneDrive\Desktop\Get-Estimates\output\seo\off-page\2026-09-08\create_management_report.py")
text = SOURCE.read_text(encoding="utf-8")


def replace_once(old, new):
    global text
    if old not in text:
        raise RuntimeError(f"Expected source text not found: {old[:100]!r}")
    text = text.replace(old, new, 1)


replace_once(
    r'BASE = Path(r"C:\Users\laiba\OneDrive\Desktop\Get-Estimates\output\seo\off-page\2026-09-08")',
    r'BASE = Path(r"C:\Users\laiba\OneDrive\Desktop\Get-Estimates\output\seo\off-page\2026-09-09")',
)
replace_once(
    'DOCX_PATH = BASE / "Get_Estimates_Complete_Off_Page_SEO_Report_2026-09-08.docx"',
    'DOCX_PATH = BASE / "Get_Estimates_Complete_Off_Page_SEO_Report_Day_1_to_2026-09-09.docx"',
)
replace_once('[40, 24, 21, 0, 0],', '[40, 25, 21, 0, 0],')
replace_once('Management report  |  8 September 2026', 'Management report  |  9 September 2026')
replace_once('Complete Off Page SEO Performance Report', 'Complete Off Page SEO Report Day 1 to Today')
replace_once(
    '[["8 September 2026", "getestimates.pk", "Project Manager"]]',
    '[["Day 1 through 9 September 2026", "getestimates.pk", "Project Manager"]]',
)
replace_once(
    'The current management-weighted off-page SEO completion is 25%. Measurement, link verification and outreach preparation are established, but earned authority is still at an early stage. Only one backlink currently meets the accepted authority standard, while editorial acceptances and confirmed placements remain at zero.',
    'From Day 1 through 9 September 2026, the management-weighted off-page SEO completion is 25%. Measurement, link verification, a published linkable resource and outreach preparation are established, but earned authority remains at an early stage. Only one backlink currently meets the accepted authority standard, while editorial acceptances and confirmed placements remain at zero.',
)
replace_once(
    'The 132 pages supplied today were used and fully audited. All are live, but only 21 link directly to the Get Estimates website. The network pattern, limited independent search visibility and lack of Search Console confirmation mean these links should be monitored rather than reported as earned authority.',
    'The 132-page batch supplied on 8 September was fully audited. All pages were live, but only 21 linked directly to the Get Estimates website. The generated-network pattern, limited independent search visibility and lack of refreshed Search Console confirmation mean these links remain monitor-only rather than earned authority.',
)

timeline = r'''
new_page(doc)

doc.add_heading("Campaign Timeline Day 1 to Today", level=1)
add_body(doc, "The campaign used compressed operational day labels, so several controlled workdays were completed on the same calendar date. The timeline below reports the real date, the action taken and the evidence outcome without double-counting preparation as placement.")

add_table(doc, ["Campaign checkpoint", "Date", "Verified work", "Outcome boundary"], [
    ["Day 1", "31 Aug", "Verified website discovery baseline; qualified 25 prospects; prepared five tailored drafts and three linkable-asset concepts", "No outreach sent; zero backlinks claimed"],
    ["Day 2", "31 Aug", "Published the Home Project Planning Checklist; verified HTTP 200, canonical, H1 and sitemap inclusion; prepared a 20-recipient wave", "No external send; production resource became the campaign asset"],
    ["Day 3", "1 Sep", "Reverified the checklist and public brand records; prepared amplification and follow-up copy", "Search Console and GA4 export unavailable; no public post"],
    ["Day 4", "2 Sep", "Checked ten public mention and citation records; documented six corrections; cleared the checklist destination hold", "Zero external edits and zero verified backlinks"],
    ["Day 5", "2 Sep", "Expanded to 36 qualified prospects and completed 20 sender-ready messages", "Messages remained prepared until authorization"],
    ["Day 6", "2 Sep", "Sent and Sent-folder-verified 13 authorized personalized emails", "Send evidence only; no acceptance or backlink"],
    ["Day 7", "2 Sep", "Recorded three delivery failures, ten no-failure-notice sends and one automated Dawn acknowledgment; verified replacement routes", "Automated receipt was not acceptance"],
    ["Day 8", "2 Sep", "Sent eight authorized corrected/new-route emails; total attempts reached 21", "One additional failure at checkpoint; zero placement"],
    ["Day 9", "2 Sep", "Verified remaining Zameen, ODBP and Faisal Raza form or WhatsApp routes", "No form or WhatsApp submission; access and approval required"],
    ["Monitoring", "6 Sep", "Prepared two new editorial pitches; confirmed a fifth address failure; reverified BeBee", "Zero new send, acceptance or placement"],
    ["Network audit", "7 Sep", "Audited 132 supplied URLs plus eight additional pages; corrected malformed, tier-only and direct-link classifications", "No supplied page added to authority count"],
    ["Full audit", "8 Sep", "Audited a second 132-page batch; tracker reached 264 supplied pages and 21 working direct network links", "Generated network remained monitor-only"],
    ["Today", "9 Sep", "Reverified BeBee and destination; checked Gmail; prepared IAP pitch; assessed JRAP and PSCE; repaired daily automation targeting", "Zero new reply, acceptance, placement or external send"],
], [2.5, 1.6, 8.1, 4.8], 7.5)

add_body(doc, "Current cumulative position: 40 qualified prospects, 25 prepared messages, 21 historical email attempts, five address-level failures, one automated acknowledgment, zero editorial acceptances, zero editorial placements and one accepted verified backlink.", bold_lead="Current cumulative position:")
'''
replace_once('new_page(doc)\n\n# Executive scorecard', timeline + '\nnew_page(doc)\n\n# Executive scorecard')

replace_once(
    '["Tailored messages prepared", "24", "Four current pitches are ready but not sent"],',
    '["Tailored messages prepared", "25", "Five current pitches are ready but not sent"],\n    ["Historical email attempts", "21", "Sent-folder evidence exists; sending is not a backlink"],\n    ["Address-level failures", "5", "Failures are retained as attempt evidence, not successful delivery"],',
)
replace_once(
    'All 132 supplied URLs were checked on 8 September 2026.',
    'All 132 URLs in the latest supplied batch were checked on 8 September 2026.',
)
replace_once('Actual Off Page SEO Work Completed', 'Actual Work Completed')
replace_once(
    'The work completed today covered verification, campaign governance, prospect research and distribution preparation.',
    'The work completed from Day 1 through today covered website and resource verification, campaign governance, citation auditing, prospect research, authorized outreach, delivery monitoring and distribution preparation.',
)
replace_once(
    '["Lahore Centre", "writeforus@lahorecentre.com", "Pitch prepared", "Approve exact recipient before send"],',
    '["Lahore Centre", "writeforus@lahorecentre.com", "Pitch prepared", "Approve exact recipient before send"],\n    ["Institute of Architects Pakistan", "info@iap.com.pk", "Pitch prepared", "Approve Media and Publication Officer recipient before send"],',
)
replace_once(
    'Homefixer.pk was placed on hold because its contributor page uses inconsistent branding and strongly backlink-led copy. Pakistan Construction and Quarry is relevant, but its available contact route emphasizes advertising; it should be used only if a free editorial route is confirmed. Neither prospect was contacted or added to qualified totals.',
    'Homefixer.pk remains on hold because its contributor page uses inconsistent branding and backlink-led copy. Pakistan Construction and Quarry remains conditional because the visible route emphasizes advertising. JRAP is suitable only for original academic research with named qualified authors and a full method, while PSCE remains on hold until a current editorial route is confirmed. None of these conditional or held routes was contacted or counted as a placement.',
)
replace_once(
    'Dawn Prism remains under monitoring. The first follow-up checkpoint is 9 September 2026. No premature duplicate submission should be made before that checkpoint.',
    'The Dawn Prism checkpoint was reviewed on 9 September. No human reply or acceptance was found, and no duplicate submission was sent.',
)
replace_once('40 qualified prospects and 24 prepared messages', '40 qualified prospects and 25 prepared messages')
replace_once('Approve and send the four current pitches', 'Approve and send the five current pitches')
replace_once('Approve and send four prepared pitches', 'Approve and send five prepared pitches')
replace_once("and today's corrected direct links", "and the latest batch's corrected direct links")
replace_once('New records added today', 'New records added on 8 Sep')
replace_once(
    '["9 September", "Monitor Dawn Prism checkpoint", "Reply, acceptance, rejection or continued no-response recorded", "None"],',
    '["10 September onward", "Record Dawn Prism as no reply at checkpoint and avoid duplicate submission", "Outcome status remains evidence-based", "Editorial follow-up approval if pursued"],',
)
replace_once('any of the four prepared outreach emails', 'any of the five prepared outreach emails')
replace_once(
    'Reporting timestamp: 8 September 2026 at 09:44 Pakistan Standard Time.',
    'Reporting timestamp: 9 September 2026 at 09:26 Pakistan Standard Time.',
)
replace_once(
    '["Gmail monitoring", "No new relevant last-day activity", "Only the connected campaign inbox was checked"],',
    '["Gmail monitoring", "21 historical attempts; five failures; no new relevant last-day activity", "Only the connected campaign inbox was checked"],',
)

evidence_files = r'''
doc.add_heading("Internal Evidence Files", level=2)
add_table(doc, ["Evidence file", "What it proves"], [
    ["output/documents/Get-Estimates-Off-Page-SEO-Daily-Execution-2026-08-31.docx", "Day 1 public baseline, 25 prospects and five drafts"],
    ["output/documents/Get-Estimates-Off-Page-SEO-Day-2-Complete-2026-08-31.docx", "Published checklist, live route and partner-wave preparation"],
    ["output/seo/off-page/2026-09-02/day-06/send-verification-report.md", "Thirteen authorized Sent-folder-verified emails"],
    ["output/seo/off-page/2026-09-02/day-07/route-and-reply-monitoring-report.md", "Three failures, Dawn receipt and replacement routes"],
    ["output/seo/off-page/2026-09-02/day-08/corrected-route-send-report.md", "Eight additional attempts and the Zameen failure"],
    ["output/seo/off-page/2026-09-07/daily-off-page-seo-report.md", "Supplied-link classification and BeBee verification"],
    ["output/seo/off-page/2026-09-08/daily-off-page-seo-report.md", "Full 132-page batch audit and 264-page inventory"],
    ["output/seo/off-page/2026-09-09/daily-off-page-seo-report.md", "Today live checks, IAP preparation and automation recovery"],
    ["outputs/01a07a14-ea55-75b2-a5cf-2252215ac8b6/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx", "Current evidence register and management dashboard"],
], [10.6, 6.4], 7.6)

'''
replace_once('doc.add_heading("Source References", level=2)', evidence_files + 'doc.add_heading("Source References", level=2)')
replace_once(
    '    "Dawn contribution guidelines: https://www.dawn.com/contribution-guidelines/",',
    '    "Dawn contribution guidelines: https://www.dawn.com/contribution-guidelines/",\n    "Institute of Architects Pakistan secretariat: https://iap.com.pk/bae-iap-secretariat/",\n    "JRAP author guidelines: https://jrap.neduet.edu.pk/guidelines.html",',
)
replace_once(
    'add_body(doc, "Off-page SEO activity is operating, measured and documented, but it is not yet complete in outcome terms. The project should report 25% practical completion, one accepted authority backlink, zero editorial placements and 21 low-quality direct network links under monitoring. The next phase must prioritize independent reputation and relationship signals rather than additional network volume.")',
    'add_body(doc, "Off-page SEO activity is operating, measured and documented, but it is not yet complete in outcome terms. The project should report 25% practical completion, one accepted authority backlink, zero editorial placements and 21 low-quality direct network links under monitoring. The next phase must prioritize independent reputation and relationship signals rather than additional network volume.")\n\ndoc.add_heading("Outcome Definitions", level=2)\nadd_table(doc, ["Term", "Management meaning"], [\n    ["Attempt", "A message appears in Sent; delivery and publication are not assumed"],\n    ["Acceptance", "A human publisher confirms editorial interest or approval"],\n    ["Placement", "An independent publisher page is live and attributable"],\n    ["Verified backlink", "A live relevant source contains a detected link to a working Get Estimates destination and passes the quality decision"],\n], [4.0, 13.0], 8.6)\n\ndoc.add_heading("Next Reporting Checkpoint", level=2)\nadd_body(doc, "Issue the next management update after a material publisher response, a profile-verification milestone, a Search Console Links refresh, or seven calendar days - whichever occurs first. Continue daily evidence logging without treating silence, delivery receipts or network-page volume as authority growth.")',
)
replace_once('subject = "Management update for 8 September 2026"', 'subject = "Management report from Day 1 through 9 September 2026"')

exec(compile(text, str(SOURCE), "exec"), {"__name__": "__main__"})

# Remove the inherited Word Title border so the cover uses typography and whitespace only.
from docx import Document
from docx.oxml.ns import qn

generated_path = Path(r"C:\Users\laiba\OneDrive\Desktop\Get-Estimates\output\seo\off-page\2026-09-09\Get_Estimates_Complete_Off_Page_SEO_Report_Day_1_to_2026-09-09.docx")
generated_doc = Document(generated_path)
title_style = generated_doc.styles["Title"]
if title_style._element.pPr is not None:
    border = title_style._element.pPr.find(qn("w:pBdr"))
    if border is not None:
        title_style._element.pPr.remove(border)
for paragraph in generated_doc.paragraphs:
    if paragraph.style.name == "Title" and paragraph._p.pPr is not None:
        border = paragraph._p.pPr.find(qn("w:pBdr"))
        if border is not None:
            paragraph._p.pPr.remove(border)
generated_doc.save(generated_path)
