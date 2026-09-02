from pathlib import Path
from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "output" / "documents" / "Get-Estimates-Off-Page-SEO-Compressed-Day-2-2026-09-02.docx"
LOGO = ROOT / "apps" / "website" / "public" / "get-estimates-logo.png"

GREEN, DARK, GOLD, CREAM, MUTED, WHITE = "155D3A", "123D2B", "D89B22", "F7F1E3", "5D6C65", "FFFFFF"

def shade(cell, fill):
    tcPr = cell._tc.get_or_add_tcPr(); shd = tcPr.find(qn("w:shd"))
    if shd is None: shd = OxmlElement("w:shd"); tcPr.append(shd)
    shd.set(qn("w:fill"), fill)

def margins(cell, top=80, start=110, bottom=80, end=110):
    tc = cell._tc.get_or_add_tcPr(); mar = tc.first_child_found_in("w:tcMar")
    if mar is None: mar = OxmlElement("w:tcMar"); tc.append(mar)
    for side, value in (("top",top),("start",start),("bottom",bottom),("end",end)):
        el = mar.find(qn(f"w:{side}"))
        if el is None: el = OxmlElement(f"w:{side}"); mar.append(el)
        el.set(qn("w:w"), str(value)); el.set(qn("w:type"), "dxa")

def run(p, text, size=9, bold=False, color=DARK, italic=False):
    r=p.add_run(text); r.bold=bold; r.italic=italic; r.font.name="Aptos"; r.font.size=Pt(size); r.font.color.rgb=RGBColor.from_string(color); return r

def para(text="", style=None, size=9.4, bold=False, color=DARK, after=4, italic=False):
    p=doc.add_paragraph(style=style); p.paragraph_format.space_after=Pt(after); p.paragraph_format.line_spacing=1.05
    if text: run(p,text,size,bold,color,italic)
    return p

def borders(table, color="D6DED9", size=4):
    pr=table._tbl.tblPr; b=pr.first_child_found_in("w:tblBorders")
    if b is None: b=OxmlElement("w:tblBorders"); pr.append(b)
    for edge in ("top","left","bottom","right","insideH","insideV"):
        e=OxmlElement(f"w:{edge}"); e.set(qn("w:val"),"single"); e.set(qn("w:sz"),str(size)); e.set(qn("w:color"),color); b.append(e)

def repeat_first_row(t):
    trPr=t.rows[0]._tr.get_or_add_trPr(); rep=OxmlElement("w:tblHeader"); rep.set(qn("w:val"),"true"); trPr.append(rep)

def table(headers, rows, widths, size=7.5):
    t=doc.add_table(rows=1, cols=len(headers)); t.alignment=WD_TABLE_ALIGNMENT.CENTER; t.autofit=False
    for i,h in enumerate(headers):
        c=t.rows[0].cells[i]; shade(c,GREEN); margins(c); c.width=Inches(widths[i]/1440); run(c.paragraphs[0],h,size+0.2,True,WHITE)
    repeat_first_row(t)
    for vals in rows:
        cells=t.add_row().cells
        for i,val in enumerate(vals):
            c=cells[i]; margins(c,65,90,65,90); c.width=Inches(widths[i]/1440); c.vertical_alignment=WD_CELL_VERTICAL_ALIGNMENT.CENTER
            if len(t.rows)%2==1: shade(c,"F4F7F5")
            run(c.paragraphs[0],str(val),size,False,DARK)
    borders(t); doc.add_paragraph().paragraph_format.space_after=Pt(1); return t

def callout(label, text, accent=GOLD):
    t=doc.add_table(rows=1,cols=1); t.autofit=False; c=t.cell(0,0); shade(c,CREAM); margins(c,120,160,120,160)
    repeat_first_row(t)
    p=c.paragraphs[0]; run(p,label+"\n",8,True,accent); run(p,text,9.2,False,DARK); borders(t,accent,8); doc.add_paragraph().paragraph_format.space_after=Pt(3)

def bullet(text):
    p=doc.add_paragraph(style="List Bullet"); p.paragraph_format.space_after=Pt(3); run(p,text,9.2)

def title(number, heading, sub):
    if number != "01": doc.add_page_break()
    para(f"{number}  {heading}","Heading 1",20,True,GREEN,2); para(sub,size=9.2,color=MUTED,after=9,italic=True)

def page_field(p):
    fld=OxmlElement("w:fldSimple"); fld.set(qn("w:instr"),"PAGE"); p._p.append(fld)

doc=Document(); sec=doc.sections[0]
sec.page_width,sec.page_height=Inches(8.5),Inches(11); sec.top_margin=sec.bottom_margin=sec.left_margin=sec.right_margin=Inches(.78); sec.header_distance=sec.footer_distance=Inches(.28)
doc.styles["Normal"].font.name="Aptos"; doc.styles["Normal"].font.size=Pt(9.5)
for n in ("Heading 1","Heading 2","Heading 3"): doc.styles[n].font.name="Aptos Display"; doc.styles[n].font.color.rgb=RGBColor.from_string(GREEN)

ht=sec.header.add_table(rows=1,cols=2,width=Inches(6.9)); ht.alignment=WD_TABLE_ALIGNMENT.CENTER
repeat_first_row(ht)
if LOGO.exists():
    shape=ht.cell(0,0).paragraphs[0].add_run().add_picture(str(LOGO),width=Inches(.72))
    shape._inline.docPr.set("descr","Get Estimates logo")
    shape._inline.docPr.set("title","Get Estimates logo")
hp=ht.cell(0,1).paragraphs[0]; hp.alignment=WD_ALIGN_PARAGRAPH.RIGHT; run(hp,"OFF-PAGE SEO  |  DAILY VERIFICATION",8,True,GREEN); borders(ht,WHITE,0)
fp=sec.footer.paragraphs[0]; fp.alignment=WD_ALIGN_PARAGRAPH.CENTER; run(fp,"Get Estimates  •  Compressed Day 2  •  2 September 2026  •  Page ",8,False,MUTED); page_field(fp)

title("01","Compressed Day 2 — Prospect Research Report","Verified research register for the 14-day accelerated off-page SEO campaign")
para("Campaign progress: 2 of 14 compressed days complete",size=14,bold=True,color=GOLD,after=3)
para("Report date: 2 September 2026  |  Workstream: Prospect Wave A",size=9.5,color=MUTED,after=12)
callout("TODAY'S RESULT","Day 2 research-level scope Complete hai. 36 relevant editorial, association, architecture, construction, property aur home-design prospects research aur score kiye gaye. Har retained prospect ke saath live URL, contact path, target page, angle aur status record hua. Koi external message, form, post ya backlink submit nahi hua.")
para("Completion scorecard", "Heading 2", 13, True, GREEN, 6)
table(["Requirement","Result","Evidence"],[
    ("30–40 prospects","Complete","36 retained opportunities"),("Live URLs","Complete","One operational URL per row"),("Contact paths","Complete","Email, form or official route recorded"),("Landing-page mapping","Complete","Relevant Get Estimates destination assigned"),("Quality checks","Complete","Four unsafe/unsuitable routes rejected"),("External activity","Not performed","0 sent, 0 submitted, 0 published, 0 backlinks claimed")],[2800,1700,5000],8)
callout("EVIDENCE BOUNDARY","Complete ka matlab aaj ka controllable research deliverable complete hai. Publication, backlink acquisition, referral traffic aur ranking future outcomes hain aur independent proof ke baghair complete claim nahi honge.",GREEN)

title("02","Qualification Method & Portfolio","Scores prioritisation ke liye hain; ye domain-authority metrics nahi hain.")
para("Scoring framework","Heading 2",13,True,GREEN,5)
table(["Factor","Weight","Decision signal"],[("Topical relevance","30","Construction, architecture, property or homeowner fit"),("Authority / quality","25","Clear ownership, useful content and non-spam context"),("Audience fit","20","Pakistan or relevant design/build audience"),("Contactability","15","Official editorial, partnership or contact route"),("Landing-page fit","10","Natural match with a useful Get Estimates page")],[2800,1200,5500],8.2)
para("Qualified portfolio","Heading 2",13,True,GREEN,5)
table(["Queue","Count","Use"],[("Priority A","10","Highest-fit editorial, association and property targets"),("Priority B","17","Good-fit partnership and niche publication targets"),("Priority C / Test","7","Lower-confidence routes requiring cautious testing"),("Future / Asset-gated","2","Global platforms requiring an eligible project/profile asset"),("Rejected / held","4","Not counted in the 36 retained prospects")],[2500,1100,5900],8.2)
callout("OUTREACH CONTROL","Research-only status ko Contacted tab tak change nahi kiya jayega jab tak authorized account se tailored message send ho aur timestamp plus receipt, sent link ya platform ID save ho.")

title("03","Priority A — First Outreach Queue","Ten highest-value prospects, subject to sender approval and final destination-page QA")
table(["Prospect","Score","Contact path","Best angle / target"],[
    ("ADA Magazine","92","editor@adapk.com","Planning resource → checklist"),("Pakistan Property Update","90","Official press/research route","Quotation planning → checklist"),("Institute of Architects Pakistan","89","info@iap.com.pk","Resource collaboration → homepage"),("Constructors Association of Pakistan","88","info@cappak.org","Client brief resource → checklist"),("APFMA","86","info.apfma@gmail.com","Furniture planning → gallery"),("ASDS","85","pr@asds.com.pk","Expert collaboration → checklist"),("Zameen","84","Official contact form","Home-improvement guide → checklist"),("Graana Blog","83","Blog/contact route","Editorial contribution → checklist"),("Dawn Prism","82","prism@dawn.com","Original service story → checklist"),("Pakistan Green Building Council","80","chapters@pakistangbc.org","Education partnership → checklist")],[2500,700,2800,3500],7.6)
callout("PRIORITY-A NEXT STEP","Har prospect ke liye unique subject line, 80–120 word value-led pitch aur one-page asset summary banegi. Generic bulk outreach use nahi hogi.",GREEN)

title("04","Priority B — Partnership & Niche Queue","Seventeen relevant opportunities retained for tailored follow-up")
table(["Prospect","Score","Route / target"],[
    ("Narrative Pakistan","78","editor@narrative.pk → checklist"),("Property & Construction Point","77","Contributor route → checklist"),("ABAD","77","Association contact → homepage"),("ODBP","75","Official contact → homepage"),("Talha Zaib","74","Email → main-gate guide"),("SA Designs","73","Email → entrance-door guide"),("Faisal Raza Architecture","73","Contact/WhatsApp → checklist"),("Al Hashim Associates","72","Official contact → checklist"),("Aman AI Design","71","Collaboration route → gallery"),("Planic Design","71","Email → checklist"),("Ali Jameel Design House","70","Email → room-door guide"),("KBR Construction","69","Email → checklist"),("Stonebox Designs","69","Email → gallery"),("Rooh Design","68","Contact button → gallery"),("BG Interiors & Decor","67","Email → room-door guide"),("Inspirations.pk","66","Email → gallery"),("The Public","65","Editorial/partnership route → checklist")],[3600,800,5100],7.15)

title("05","Priority C, Future & Quality Rejections","Lower-confidence tests are separated from asset-gated and rejected routes")
para("Priority C / test queue","Heading 2",13,True,GREEN,4)
table(["Prospect","Score","Control"],[("Daily Pakistan English","63","Original editorial pitch only"),("Times of Karachi","62","Local service angle; verify desk"),("Express Tribune","61","Service-journalism pitch; verify desk"),("Home Decor Pakistan","59","Partnership test; no link exchange"),("Homez Decorz","58","Partnership test; no link exchange"),("Home Solutions PK","57","Verify decision-maker first"),("Interior Insight","56","Partnership test; relevance check")],[3500,900,5100],7.8)
para("Future / asset-gated","Heading 2",13,True,GREEN,4)
table(["Platform","Score","Why held"],[("ArchDaily","55","Requires an eligible built project or original publishable asset"),("Architizer","53","Requires a credible project/profile feature candidate")],[3500,900,5100],8)
para("Quality rejections","Heading 2",13,True,GREEN,4)
table(["Candidate","Decision reason"],[("PropertyDeals.pk write-for-us","Placeholder-style editorial detail; insufficient trust"),("Pakistan GBC paid membership","Paid membership is not an earned backlink tactic"),("Pakistan Housing Authority","Government information route; unsuitable for this outreach"),("The Pakistan Today","Ownership/editorial quality not sufficiently verified")],[3300,6200],7.8)

title("06","Evidence, Status & Day 3 Handoff","Manager checkpoint and the next controllable work package")
para("Evidence produced","Heading 2",13,True,GREEN,5)
table(["Artifact","Purpose","Status"],[("prospect-wave-a.md","36-row operational register","Complete"),("2026-09-02 README","Scope and evidence boundary","Complete"),("Daily verification report","Manager-facing summary and handoff","Complete")],[3200,4700,1600],8.2)
para("Campaign status","Heading 2",13,True,GREEN,5)
table(["Measure","Result"],[("Compressed days complete","2 of 14"),("Compressed days remaining","12"),("Prospects qualified today","36"),("External actions today","0 sent / 0 submitted / 0 published"),("Backlinks acquired today","0 claimed"),("Next work package","Day 3 — outreach asset and draft sprint")],[4100,5400],8.4)
callout("DAY 3 OBJECTIVE","Priority A prospects ke liye tailored outreach kit tayyar hogi: unique subject lines, concise pitch drafts, approved claims, landing-page QA checklist aur evidence fields. Sender approval ke baghair messages draft status mein rahenge.")
callout("MANAGER SUMMARY","Missed 8:30 reminder ke bawajood aaj ka Day 2 manually run karke complete kiya gaya. Campaign ab 2/14 complete hai. Research verified aur documented hai; external outreach aur earned-link outcomes abhi pending hain.",GREEN)

props=doc.core_properties; props.title="Get Estimates — Off-Page SEO Compressed Day 2 Report"; props.subject="Prospect Wave A research, qualification and verification"; props.author="Get Estimates"; props.keywords="Get Estimates, off-page SEO, prospect research, Day 2"; props.comments="Research only; no external outreach or backlink claimed."
OUT.parent.mkdir(parents=True,exist_ok=True); doc.save(OUT); print(OUT)
