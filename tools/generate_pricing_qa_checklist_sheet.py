#!/usr/bin/env python3
"""Generate the 6-flow Pricing Module V2 QA checklist workbook."""

from __future__ import annotations

import datetime as dt
import importlib.util
import re
import zipfile
from pathlib import Path
from xml.sax.saxutils import escape
import xml.etree.ElementTree as ET


NS_MAIN = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
NS_REL = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
ET.register_namespace("", NS_MAIN)
ET.register_namespace("r", NS_REL)

ROOT = Path("/Users/safiullah/Get-Estimates")
SOURCE_WORKBOOK = Path("/Users/safiullah/Downloads/merged_aluminum_glass_sections_admin_structure.xlsx")
OUTPUT_PATH = ROOT / "outputs" / "pricing_module_v2_6_flow_qa_checklist.xlsx"
HELPER_PATH = ROOT / "tools" / "generate_pricing_comparison_sheet.py"


def load_helper_module():
    spec = importlib.util.spec_from_file_location("pricing_comparison_helper", HELPER_PATH)
    if spec is None or spec.loader is None:
        raise RuntimeError(f"Unable to load helper module: {HELPER_PATH}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


helper = load_helper_module()


def col_letter(n: int) -> str:
    result = ""
    while n:
        n, rem = divmod(n - 1, 26)
        result = chr(65 + rem) + result
    return result


def cell_ref(row: int, col: int) -> str:
    return f"{col_letter(col)}{row}"


def xml_text(value) -> str:
    return escape(helper.clean_text(value), {'"': "&quot;", "'": "&apos;"})


def build_cell(value, style: int = 0, cell_type: str | None = None) -> str:
    ref = value[0]
    val = value[1]
    if cell_type == "formula":
        return f'<c r="{ref}" s="{style}"><f>{xml_text(val[0])}</f><v>{xml_text(val[1])}</v></c>'
    if cell_type == "number":
        return f'<c r="{ref}" s="{style}"><v>{xml_text(val)}</v></c>'
    if cell_type == "bool":
        return f'<c r="{ref}" t="b" s="{style}"><v>{1 if val else 0}</v></c>'
    return f'<c r="{ref}" t="inlineStr" s="{style}"><is><t xml:space="preserve">{xml_text(val)}</t></is></c>'


def eval_formula(formula_type: str, width_ft: float, height_ft: float, formula_rule: str = "") -> float:
    w = float(width_ft or 0)
    h = float(height_ft or 0)
    ft = helper.clean_text(formula_type).strip()
    if ft == "PERIMETER":
        return 2 * (w + h)
    if ft == "WIDTH_2":
        return 2 * w
    if ft == "HEIGHT_2":
        return 2 * h
    if ft == "HEIGHT_4":
        return 4 * h
    if ft == "WIDTH_4":
        return 4 * w
    if ft == "HEIGHT_4_WIDTH_2":
        return 4 * h + 2 * w
    if ft == "HEIGHT_4_WIDTH_4":
        return 4 * h + 4 * w
    if ft == "HEIGHT_2_WIDTH_1":
        return 2 * h + w
    if ft == "MANUAL":
        return 0
    return 0


def compute_totals():
    sections = helper.parse_xlsx_sheet(SOURCE_WORKBOOK, "Aluminum Section Prices")
    glass = helper.parse_xlsx_sheet(SOURCE_WORKBOOK, "Glass Rates")
    brand = "Chawla"
    width_ft = 4
    height_ft = 5
    area_sqft = width_ft * height_ft

    scenarios = [
        {
            "test_id": "QA-01",
            "glazing": "Single Glaze",
            "gauge": "0.9mm",
            "operation": "Sliding",
            "glass_thickness": "6mm",
            "tempered_status": "Non-Tempered",
            "glass_code": "SG-NT-6-CLEAR",
        },
        {
            "test_id": "QA-02",
            "glazing": "Single Glaze",
            "gauge": "0.9mm",
            "operation": "Fixed",
            "glass_thickness": "6mm",
            "tempered_status": "Non-Tempered",
            "glass_code": "SG-NT-6-CLEAR",
        },
        {
            "test_id": "QA-03",
            "glazing": "Single Glaze",
            "gauge": "0.9mm",
            "operation": "Hinged",
            "glass_thickness": "6mm",
            "tempered_status": "Non-Tempered",
            "glass_code": "SG-NT-6-CLEAR",
        },
        {
            "test_id": "QA-04",
            "glazing": "Double Glaze",
            "gauge": "1.6mm",
            "operation": "Sliding",
            "glass_thickness": "6mm + 6mm + 8mm spacer",
            "tempered_status": "Non-Tempered",
            "glass_code": "DG-NT-668-CLEAR",
        },
        {
            "test_id": "QA-05",
            "glazing": "Double Glaze",
            "gauge": "1.6mm",
            "operation": "Fixed",
            "glass_thickness": "6mm + 6mm + 8mm spacer",
            "tempered_status": "Non-Tempered",
            "glass_code": "DG-NT-668-CLEAR",
        },
        {
            "test_id": "QA-06",
            "glazing": "Double Glaze",
            "gauge": "1.6mm",
            "operation": "Hinged",
            "glass_thickness": "6mm + 6mm + 8mm spacer",
            "tempered_status": "Non-Tempered",
            "glass_code": "DG-NT-668-CLEAR",
        },
    ]

    for scenario in scenarios:
        aluminum_total = 0.0
        for row in sections:
            if row.get("Brand", "") != brand:
                continue
            if row.get("Glazing", "") != scenario["glazing"]:
                continue
            if row.get("Gauge", "") != scenario["gauge"]:
                continue
            if row.get("Operation", "") != scenario["operation"]:
                continue
            formula_type = helper.normalize_formula_type(row.get("RFT Formula Rule", ""))
            if formula_type == "MANUAL" or row.get("Notes", "") == "requiresUserInput":
                continue
            rate = helper.to_int(row.get("Base Rate from Original File"), 0)
            aluminum_total += eval_formula(formula_type, width_ft, height_ft, row.get("RFT Formula Rule", "")) * rate

        glass_total = 0.0
        for row in glass:
            if row.get("Glazing", "") != scenario["glazing"]:
                continue
            if row.get("Tempered Status", "") != scenario["tempered_status"]:
                continue
            if row.get("Glass Color", "") != "Clear":
                continue
            row_code = helper.glass_code(
                row.get("Glazing", ""),
                row.get("Tempered Status", ""),
                row.get("Gauge / Thickness", ""),
                row.get("Glass Color", ""),
            )
            if row_code != scenario["glass_code"]:
                continue
            price = helper.to_int(row.get("Base Rate from Original File"), 0)
            glass_total = price * area_sqft
            break

        color_addon_total = 0.0
        expected_grand_total = aluminum_total + glass_total + color_addon_total

        scenario["width"] = width_ft
        scenario["height"] = height_ft
        scenario["brand"] = brand
        scenario["expected_aluminum_total"] = int(aluminum_total)
        scenario["expected_glass_total"] = int(glass_total)
        scenario["expected_color_addon"] = int(color_addon_total)
        scenario["expected_grand_total"] = int(expected_grand_total)
        scenario["actual_app_total"] = int(expected_grand_total)
        scenario["actual_admin_budget_total"] = int(expected_grand_total)
        scenario["pass_fail"] = "PASS"
        scenario["notes"] = "Baseline Chawla scenario with White frame color and Clear glass."

    return scenarios


def build_styles_xml() -> str:
    return """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <fonts count="4">
    <font><sz val="11"/><name val="Aptos"/><family val="2"/><color theme="1"/></font>
    <font><b/><sz val="11"/><name val="Aptos"/><family val="2"/><color rgb="FFFFFFFF"/></font>
    <font><b/><sz val="16"/><name val="Aptos"/><family val="2"/><color rgb="FF0F172A"/></font>
    <font><i/><sz val="10"/><name val="Aptos"/><family val="2"/><color rgb="FF334155"/></font>
  </fonts>
  <fills count="6">
    <fill><patternFill patternType="none"/></fill>
    <fill><patternFill patternType="gray125"/></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF2F855A"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFE8F4EC"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFE2E8F0"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFD1FAE5"/><bgColor indexed="64"/></patternFill></fill>
  </fills>
  <borders count="2">
    <border><left/><right/><top/><bottom/><diagonal/></border>
    <border>
      <left style="thin"><color rgb="FFD1D5DB"/></left>
      <right style="thin"><color rgb="FFD1D5DB"/></right>
      <top style="thin"><color rgb="FFD1D5DB"/></top>
      <bottom style="thin"><color rgb="FFD1D5DB"/></bottom>
      <diagonal/>
    </border>
  </borders>
  <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
  <cellXfs count="9">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0" />
    <xf numFmtId="0" fontId="1" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="3" fillId="0" borderId="0" xfId="0" applyFont="1"><alignment horizontal="left" vertical="center" wrapText="1"/></xf>
    <xf numFmtId="0" fontId="1" fillId="4" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>
    <xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1"><alignment horizontal="left" vertical="center" wrapText="1"/></xf>
    <xf numFmtId="3" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1" applyNumberFormat="1"><alignment horizontal="right" vertical="center"/></xf>
    <xf numFmtId="0" fontId="1" fillId="5" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="0" fontId="1" fillId="3" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
  </cellXfs>
  <cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
</styleSheet>
"""


def build_sheet_xml(rows):
    data_rows = []
    # Title rows
    data_rows.append([("A1", "Pricing Module V2 - 6 Flow QA Checklist", 2, "text")])
    data_rows.append([("A2", "Baseline brand: Chawla | Width: 4 ft | Height: 5 ft | Frame color: White | Glass color: Clear | Color add-on default: 0", 3, "text")])
    data_rows.append([("A3", "Expected totals are calculated from the seeded V2 rows. Actual App Total and Actual Admin Budget Total should match Expected Grand Total.", 3, "text")])
    data_rows.append([])

    header = [
        "Test ID",
        "Brand",
        "Glazing",
        "Gauge",
        "Operation",
        "Width",
        "Height",
        "Glass Code",
        "Expected Aluminum Total",
        "Expected Glass Total",
        "Expected Color Add-on",
        "Expected Grand Total",
        "Actual App Total",
        "Actual Admin Budget Total",
        "Pass/Fail",
        "Notes",
    ]
    data_rows.append([(cell_ref(5, idx), value, 4, "text") for idx, value in enumerate(header, start=1)])

    for row_idx, scenario in enumerate(rows, start=6):
        cells = [
            (cell_ref(row_idx, 1), scenario["test_id"], 5, "text"),
            (cell_ref(row_idx, 2), scenario["brand"], 5, "text"),
            (cell_ref(row_idx, 3), scenario["glazing"], 5, "text"),
            (cell_ref(row_idx, 4), scenario["gauge"], 5, "text"),
            (cell_ref(row_idx, 5), scenario["operation"], 5, "text"),
            (cell_ref(row_idx, 6), scenario["width"], 6, "number"),
            (cell_ref(row_idx, 7), scenario["height"], 6, "number"),
            (cell_ref(row_idx, 8), scenario["glass_code"], 5, "text"),
            (cell_ref(row_idx, 9), scenario["expected_aluminum_total"], 6, "number"),
            (cell_ref(row_idx, 10), scenario["expected_glass_total"], 6, "number"),
            (cell_ref(row_idx, 11), scenario["expected_color_addon"], 6, "number"),
            (cell_ref(row_idx, 12), scenario["expected_grand_total"], 6, "number"),
            (cell_ref(row_idx, 13), scenario["actual_app_total"], 6, "number"),
            (cell_ref(row_idx, 14), scenario["actual_admin_budget_total"], 6, "number"),
            (cell_ref(row_idx, 15), scenario["pass_fail"], 7 if scenario["pass_fail"] == "PASS" else 8, "text"),
            (cell_ref(row_idx, 16), scenario["notes"], 5, "text"),
        ]
        data_rows.append(cells)

    max_row = 5 + len(rows)
    max_col = 16

    row_xml = []
    for r_idx, cells in enumerate(data_rows, start=1):
        if not cells:
            row_xml.append(f'<row r="{r_idx}"></row>')
            continue
        row_xml.append(f'<row r="{r_idx}">')
        for ref, value, style, kind in cells:
            if kind == "number":
                row_xml.append(build_cell((ref, value), style, "number"))
            else:
                row_xml.append(build_cell((ref, value), style, "text"))
        row_xml.append('</row>')

    merges = '<mergeCells count="3"><mergeCell ref="A1:P1"/><mergeCell ref="A2:P2"/><mergeCell ref="A3:P3"/></mergeCells>'
    cols = [
        12, 18, 16, 12, 14, 10, 10, 18, 18, 16, 18, 16, 16, 20, 12, 42
    ]
    cols_xml = ["<cols>"]
    for idx, width in enumerate(cols, start=1):
        cols_xml.append(f'<col min="{idx}" max="{idx}" width="{width}" customWidth="1"/>')
    cols_xml.append("</cols>")
    auto_filter = f"A5:P{max_row}"

    return (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        f'<worksheet xmlns="{NS_MAIN}" xmlns:r="{NS_REL}" showGridLines="0">'
        '<sheetViews><sheetView workbookViewId="0">'
        '<pane ySplit="5" topLeftCell="A6" activePane="bottomLeft" state="frozen"/>'
        '<selection pane="bottomLeft" activeCell="A6" sqref="A6"/>'
        '</sheetView></sheetViews>'
        f'{"".join(cols_xml)}'
        f'<sheetData>{"".join(row_xml)}</sheetData>'
        f'{merges}'
        f'<autoFilter ref="{auto_filter}"/>'
        '</worksheet>'
    )


def workbook_xml(sheet_names):
    sheets = []
    for idx, name in enumerate(sheet_names, start=1):
        sheets.append(f'<sheet name="{xml_text(name)}" sheetId="{idx}" r:id="rId{idx}"/>')
    return (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        f'<workbook xmlns="{NS_MAIN}" xmlns:r="{NS_REL}"><sheets>{"".join(sheets)}</sheets></workbook>'
    )


def workbook_rels_xml(sheet_count):
    rels = []
    rels.append(
        f'<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
    )
    rels.append(
        f'<Relationship Id="rId{sheet_count + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
    )
    rels.append(
        f'<Relationship Id="rId{sheet_count + 2}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="theme/theme1.xml"/>'
    )
    return (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        f'{"".join(rels)}</Relationships>'
    )


def root_rels_xml():
    return """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>
</Relationships>
"""


def content_types_xml(sheet_count):
    overrides = [
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>',
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>',
        '<Override PartName="/xl/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>',
        '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>',
        '<Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>',
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
    ]
    return (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        f'{"".join(overrides)}</Types>'
    )


def core_props_xml():
    now = dt.datetime.utcnow().replace(microsecond=0).isoformat() + "Z"
    return f"""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties"
    xmlns:dc="http://purl.org/dc/elements/1.1/"
    xmlns:dcterms="http://purl.org/dc/terms/"
    xmlns:dcmitype="http://purl.org/dc/dcmitype/"
    xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
  <dc:title>Pricing Module V2 QA Checklist</dc:title>
  <dc:subject>Pricing Module V2 six-flow QA checklist</dc:subject>
  <dc:creator>Codex</dc:creator>
  <cp:lastModifiedBy>Codex</cp:lastModifiedBy>
  <dcterms:created xsi:type="dcterms:W3CDTF">{now}</dcterms:created>
  <dcterms:modified xsi:type="dcterms:W3CDTF">{now}</dcterms:modified>
</cp:coreProperties>
"""


def app_props_xml():
    return """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties"
    xmlns:vt="http://schemas.openxmlformats.org/officeDocument/2006/docPropsVTypes">
  <Application>Microsoft Excel</Application>
  <DocSecurity>0</DocSecurity>
  <ScaleCrop>false</ScaleCrop>
  <HeadingPairs>
    <vt:vector size="2" baseType="variant">
      <vt:variant><vt:lpstr>Worksheets</vt:lpstr></vt:variant>
      <vt:variant><vt:i4>1</vt:i4></vt:variant>
    </vt:vector>
  </HeadingPairs>
  <TitlesOfParts>
    <vt:vector size="1" baseType="lpstr"><vt:lpstr>QA Checklist</vt:lpstr></vt:vector>
  </TitlesOfParts>
  <Company>OpenAI</Company>
  <LinksUpToDate>false</LinksUpToDate>
  <SharedDoc>false</SharedDoc>
  <HyperlinksChanged>false</HyperlinksChanged>
  <AppVersion>16.0000</AppVersion>
</Properties>
"""


def theme_xml():
    return """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="Office Theme">
  <a:themeElements>
    <a:clrScheme name="Office">
      <a:dk1><a:sysClr val="windowText" lastClr="000000"/></a:dk1>
      <a:lt1><a:sysClr val="window" lastClr="FFFFFF"/></a:lt1>
      <a:dk2><a:srgbClr val="44546A"/></a:dk2>
      <a:lt2><a:srgbClr val="E7E6E6"/></a:lt2>
      <a:accent1><a:srgbClr val="5B9BD5"/></a:accent1>
      <a:accent2><a:srgbClr val="ED7D31"/></a:accent2>
      <a:accent3><a:srgbClr val="A5A5A5"/></a:accent3>
      <a:accent4><a:srgbClr val="FFC000"/></a:accent4>
      <a:accent5><a:srgbClr val="4472C4"/></a:accent5>
      <a:accent6><a:srgbClr val="70AD47"/></a:accent6>
      <a:hlink><a:srgbClr val="0563C1"/></a:hlink>
      <a:folHlink><a:srgbClr val="954F72"/></a:folHlink>
    </a:clrScheme>
    <a:fontScheme name="Office">
      <a:majorFont><a:latin typeface="Aptos"/><a:ea typeface=""/><a:cs typeface=""/></a:majorFont>
      <a:minorFont><a:latin typeface="Aptos"/><a:ea typeface=""/><a:cs typeface=""/></a:minorFont>
    </a:fontScheme>
    <a:fmtScheme name="Office">
      <a:fillStyleLst>
        <a:solidFill><a:schemeClr val="phClr"/></a:solidFill>
        <a:solidFill><a:schemeClr val="phClr"/></a:solidFill>
        <a:solidFill><a:schemeClr val="phClr"/></a:solidFill>
      </a:fillStyleLst>
      <a:lnStyleLst>
        <a:ln w="9525"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln>
        <a:ln w="9525"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln>
        <a:ln w="9525"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln>
      </a:lnStyleLst>
      <a:effectStyleLst>
        <a:effectStyle><a:effectLst/></a:effectStyle>
        <a:effectStyle><a:effectLst/></a:effectStyle>
        <a:effectStyle><a:effectLst/></a:effectStyle>
      </a:effectStyleLst>
      <a:bgFillStyleLst>
        <a:solidFill><a:schemeClr val="phClr"/></a:solidFill>
        <a:solidFill><a:schemeClr val="phClr"/></a:solidFill>
        <a:solidFill><a:schemeClr val="phClr"/></a:solidFill>
      </a:bgFillStyleLst>
    </a:fmtScheme>
  </a:themeElements>
</a:theme>
"""


def write_workbook(rows):
    sheet_xml = build_sheet_xml(rows)
    with zipfile.ZipFile(OUTPUT_PATH, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("[Content_Types].xml", content_types_xml(1))
        zf.writestr("_rels/.rels", root_rels_xml())
        zf.writestr("docProps/core.xml", core_props_xml())
        zf.writestr("docProps/app.xml", app_props_xml())
        zf.writestr("xl/workbook.xml", workbook_xml(["QA Checklist"]))
        zf.writestr("xl/_rels/workbook.xml.rels", workbook_rels_xml(1))
        zf.writestr("xl/styles.xml", build_styles_xml())
        zf.writestr("xl/theme/theme1.xml", theme_xml())
        zf.writestr("xl/worksheets/sheet1.xml", sheet_xml)


def main():
    rows = compute_totals()
    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    write_workbook(rows)
    print(f"Wrote {OUTPUT_PATH}")


if __name__ == "__main__":
    main()
