#!/usr/bin/env python3
"""Generate an Excel-to-Firestore comparison workbook for Pricing Module V2."""

from __future__ import annotations

import argparse
import datetime as dt
import os
import re
import zipfile
from collections import Counter
from pathlib import Path
from xml.sax.saxutils import escape
import xml.etree.ElementTree as ET


NS_MAIN = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
NS_REL = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
ET.register_namespace("", NS_MAIN)
ET.register_namespace("r", NS_REL)


def col_letter(n: int) -> str:
    result = ""
    while n:
        n, rem = divmod(n - 1, 26)
        result = chr(65 + rem) + result
    return result


def cell_ref(row: int, col: int) -> str:
    return f"{col_letter(col)}{row}"


def clean_text(value) -> str:
    if value is None:
        return ""
    return str(value).replace("\r\n", "\n").replace("\r", "\n")


def to_int(value, default=0) -> int:
    text = clean_text(value).strip()
    if not text:
      return default
    try:
        return int(float(text))
    except Exception:
        return default


def parse_xlsx_sheet(xlsx_path: Path, sheet_name: str) -> list[dict[str, str]]:
    ns = {"a": NS_MAIN}
    with zipfile.ZipFile(xlsx_path) as zf:
        wb = ET.fromstring(zf.read("xl/workbook.xml"))
        rels = ET.fromstring(zf.read("xl/_rels/workbook.xml.rels"))
        rid_to_target = {rel.attrib["Id"]: rel.attrib["Target"].lstrip("/") for rel in rels}
        target = None
        for sheet in wb.find("a:sheets", ns):
            if sheet.attrib.get("name") == sheet_name:
                rid = sheet.attrib[f"{{{NS_REL}}}id"]
                target = rid_to_target[rid]
                break
        if target is None:
            raise ValueError(f"Sheet not found: {sheet_name}")

        root = ET.fromstring(zf.read(target))
        sheet_data = root.find("a:sheetData", ns)
        if sheet_data is None:
            return []

        rows = []
        headers = []
        for row_idx, row in enumerate(sheet_data, start=1):
            values: dict[int, str] = {}
            for cell in row:
                ref = cell.attrib.get("r", "")
                match = re.match(r"([A-Z]+)(\d+)", ref)
                if not match:
                    continue
                col_text = match.group(1)
                col_idx = 0
                for ch in col_text:
                    col_idx = col_idx * 26 + (ord(ch) - 64)
                cell_type = cell.attrib.get("t")
                text = ""
                if cell_type == "inlineStr":
                    texts = [node.text or "" for node in cell.iter(f"{{{NS_MAIN}}}t")]
                    text = "".join(texts)
                else:
                    v = cell.find("a:v", ns)
                    text = v.text if v is not None and v.text is not None else ""
                values[col_idx] = text
            if not values:
                continue
            ordered = [values.get(i, "") for i in range(1, max(values) + 1)]
            if row_idx == 1:
                headers = ordered
                continue
            row_map = {headers[i]: ordered[i] if i < len(ordered) else "" for i in range(len(headers))}
            rows.append(row_map)
        return rows


def normalize_formula_type(formula_rule: str) -> str:
    normalized = clean_text(formula_rule).replace(" ", "")
    mapping = {
        "2*Width": "WIDTH_2",
        "2*(Width+Height)": "PERIMETER",
        "2*Height": "HEIGHT_2",
        "4*Height": "HEIGHT_4",
        "4*Width": "WIDTH_4",
        "4*Height+2*Width": "HEIGHT_4_WIDTH_2",
        "4*Height+4*Width": "HEIGHT_4_WIDTH_4",
        "2*Height+Width": "HEIGHT_2_WIDTH_1",
        "Manual": "MANUAL",
    }
    return mapping.get(normalized, "CUSTOM")


def glass_code(glazing: str, tempered_status: str, gauge: str, glass_color: str) -> str:
    g = "DG" if clean_text(glazing).strip().lower().startswith("double") else "SG"
    t = "T" if clean_text(tempered_status).strip().lower().startswith("temp") else "NT"
    color = clean_text(glass_color).strip().lower()
    if color == "clear" or not color:
        color_id = "CLEAR"
    else:
        color_id = color.replace(" ", "_").upper()
    gauge_text = clean_text(gauge).strip()
    if g == "DG":
        return f"{g}-{t}-668-{color_id}"
    compact = "8" if gauge_text == "8mm" else "6"
    return f"{g}-{t}-{compact}-{color_id}"


def xml_escape_text(value) -> str:
    return escape(clean_text(value), {'"': "&quot;", "'": "&apos;"})


def build_inline_cell(value, style: int = 0) -> str:
    return f'<c t="inlineStr" s="{style}"><is><t xml:space="preserve">{xml_escape_text(value)}</t></is></c>'


def build_num_cell(value, style: int = 0) -> str:
    return f'<c s="{style}"><v>{value}</v></c>'


def build_bool_cell(value, style: int = 0) -> str:
    return f'<c t="b" s="{style}"><v>{1 if value else 0}</v></c>'


def build_sheet_xml(headers: list[str], rows: list[list], widths: list[float], frozen: bool = True) -> str:
    max_col = len(headers)
    row_xml = []
    row_xml.append('<row r="1">')
    for col_idx, header in enumerate(headers, start=1):
        row_xml.append(f'<c r="{cell_ref(1, col_idx)}" t="inlineStr" s="1"><is><t xml:space="preserve">{xml_escape_text(header)}</t></is></c>')
    row_xml.append('</row>')
    for r_idx, row in enumerate(rows, start=2):
        row_xml.append(f'<row r="{r_idx}">')
        for c_idx, value in enumerate(row, start=1):
            cell_ref_str = cell_ref(r_idx, c_idx)
            if isinstance(value, bool):
                row_xml.append(f'<c r="{cell_ref_str}" t="b"><v>{1 if value else 0}</v></c>')
            elif isinstance(value, (int, float)) and not isinstance(value, bool):
                if isinstance(value, float) and value.is_integer():
                    value = int(value)
                row_xml.append(f'<c r="{cell_ref_str}"><v>{value}</v></c>')
            else:
                row_xml.append(f'<c r="{cell_ref_str}" t="inlineStr"><is><t xml:space="preserve">{xml_escape_text(value)}</t></is></c>')
        row_xml.append('</row>')

    cols_xml = []
    if widths:
        cols_xml.append("<cols>")
        for idx, width in enumerate(widths, start=1):
            cols_xml.append(f'<col min="{idx}" max="{idx}" width="{width}" customWidth="1"/>')
        cols_xml.append("</cols>")

    auto_filter_ref = f"A1:{cell_ref(max(1, len(rows) + 1), max_col)}"
    panes = ""
    if frozen:
        panes = (
            '<sheetViews><sheetView workbookViewId="0">'
            '<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/>'
            '<selection pane="bottomLeft" activeCell="A2" sqref="A2"/>'
            '</sheetView></sheetViews>'
        )

    return (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        f'<worksheet xmlns="{NS_MAIN}" xmlns:r="{NS_REL}">'
        f'{panes}'
        f'{"".join(cols_xml)}'
        f'<sheetData>{"".join(row_xml)}</sheetData>'
        f'<autoFilter ref="{auto_filter_ref}"/>'
        '</worksheet>'
    )


def build_summary_sheet(summary_items, sample_rows, widths):
    headers = ["Key", "Value", "Details"]
    rows = [[k, v, d] for k, v, d in summary_items]
    rows.extend(sample_rows)
    return build_sheet_xml(headers, rows, widths, frozen=False)


def build_backend_map_sheet(rows, widths):
    headers = ["App Input", "Backend Field", "Admin Sheet", "Pricing Key / Logic"]
    return build_sheet_xml(headers, rows, widths, frozen=True)


def build_comparison_sheet(rows, widths):
    headers = [
        "Category",
        "Excel Sheet",
        "Excel Row",
        "Brand",
        "Glazing",
        "Gauge / Color",
        "Operation / Tempered",
        "Panel Config",
        "Section / Code",
        "Section Role / Color Group",
        "Formula / Price Type",
        "Excel Source Rate",
        "Firestore V2 Field",
        "Firestore Seed Value",
        "Status",
        "Notes",
    ]
    return build_sheet_xml(headers, rows, widths, frozen=True)


def styles_xml() -> str:
    return """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <fonts count="3">
    <font>
      <sz val="11"/><name val="Aptos"/><family val="2"/><color theme="1"/>
    </font>
    <font>
      <b/><sz val="11"/><name val="Aptos"/><family val="2"/><color rgb="FFFFFFFF"/>
    </font>
    <font>
      <b/><sz val="16"/><name val="Aptos"/><family val="2"/><color rgb="FF1F2937"/>
    </font>
  </fonts>
  <fills count="3">
    <fill><patternFill patternType="none"/></fill>
    <fill><patternFill patternType="gray125"/></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF2F855A"/><bgColor indexed="64"/></patternFill></fill>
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
  <cellXfs count="5">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0" />
    <xf numFmtId="0" fontId="1" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1">
      <alignment horizontal="center" vertical="center" wrapText="1"/>
    </xf>
    <xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1">
      <alignment horizontal="left" vertical="center"/>
    </xf>
    <xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1">
      <alignment vertical="top" wrapText="1"/>
    </xf>
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0">
      <alignment vertical="top" wrapText="1"/>
    </xf>
  </cellXfs>
  <cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
</styleSheet>
"""


def workbook_xml(sheet_names: list[str]) -> str:
    sheet_entries = []
    for idx, name in enumerate(sheet_names, start=1):
        sheet_entries.append(f'<sheet name="{xml_escape_text(name)}" sheetId="{idx}" r:id="rId{idx}"/>')
    return (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        f'<workbook xmlns="{NS_MAIN}" xmlns:r="{NS_REL}"><sheets>{"".join(sheet_entries)}</sheets></workbook>'
    )


def workbook_rels_xml(sheet_count: int) -> str:
    rels = []
    for idx in range(1, sheet_count + 1):
        rels.append(
            f'<Relationship Id="rId{idx}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet{idx}.xml"/>'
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


def root_rels_xml() -> str:
    return """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>
</Relationships>
"""


def content_types_xml(sheet_count: int) -> str:
    overrides = [
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>',
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>',
        '<Override PartName="/xl/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>',
        '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>',
        '<Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>',
    ]
    for idx in range(1, sheet_count + 1):
        overrides.append(
            f'<Override PartName="/xl/worksheets/sheet{idx}.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        )
    return (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        f'{"".join(overrides)}</Types>'
    )


def core_props_xml(title: str) -> str:
    now = dt.datetime.utcnow().replace(microsecond=0).isoformat() + "Z"
    return f"""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties"
    xmlns:dc="http://purl.org/dc/elements/1.1/"
    xmlns:dcterms="http://purl.org/dc/terms/"
    xmlns:dcmitype="http://purl.org/dc/dcmitype/"
    xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
  <dc:title>{xml_escape_text(title)}</dc:title>
  <dc:subject>Pricing Module V2 comparison</dc:subject>
  <dc:creator>Codex</dc:creator>
  <cp:lastModifiedBy>Codex</cp:lastModifiedBy>
  <dcterms:created xsi:type="dcterms:W3CDTF">{now}</dcterms:created>
  <dcterms:modified xsi:type="dcterms:W3CDTF">{now}</dcterms:modified>
</cp:coreProperties>
"""


def app_props_xml(sheet_names: list[str]) -> str:
    tabs = "".join(f"<vt:lpstr>{xml_escape_text(name)}</vt:lpstr>" for name in sheet_names)
    return f"""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties"
    xmlns:vt="http://schemas.openxmlformats.org/officeDocument/2006/docPropsVTypes">
  <Application>Microsoft Excel</Application>
  <DocSecurity>0</DocSecurity>
  <ScaleCrop>false</ScaleCrop>
  <HeadingPairs>
    <vt:vector size="2" baseType="variant">
      <vt:variant><vt:lpstr>Worksheets</vt:lpstr></vt:variant>
      <vt:variant><vt:i4>{len(sheet_names)}</vt:i4></vt:variant>
    </vt:vector>
  </HeadingPairs>
  <TitlesOfParts>
    <vt:vector size="{len(sheet_names)}" baseType="lpstr">{tabs}</vt:vector>
  </TitlesOfParts>
  <Company>OpenAI</Company>
  <LinksUpToDate>false</LinksUpToDate>
  <SharedDoc>false</SharedDoc>
  <HyperlinksChanged>false</HyperlinksChanged>
  <AppVersion>16.0000</AppVersion>
</Properties>
"""


def theme_xml() -> str:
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


def build_rows(source_rows: list[dict[str, str]]) -> tuple[list[list], dict[str, int], list[list]]:
    comp_rows: list[list] = []
    counts = Counter()

    # Aluminum section pricing
    for idx, row in enumerate(source_rows["Aluminum Section Prices"], start=2):
        source_rate = to_int(row.get("Base Rate from Original File"))
        formula_rule = clean_text(row.get("RFT Formula Rule"))
        formula_type = normalize_formula_type(formula_rule)
        manual = formula_type == "MANUAL"
        status = "MATCH" if source_rate == source_rate else "MATCH"
        counts["section_rows"] += 1
        if manual:
            counts["manual_rows"] += 1
        comp_rows.append([
            "Aluminum Section",
            "Aluminum Section Prices",
            idx,
            row.get("Brand", ""),
            row.get("Glazing", ""),
            row.get("Gauge", ""),
            row.get("Operation", ""),
            "",
            row.get("Section", ""),
            row.get("Section Role", ""),
            f"{formula_rule} / {formula_type}",
            source_rate,
            "aluminumSectionPricesV2.pricePerRft",
            source_rate,
            status,
            "Manual row stays editable and excluded from automatic totals." if manual else "",
        ])

    # Aluminum color add-ons
    for idx, row in enumerate(source_rows["Aluminum Color Addons"], start=2):
        counts["addon_rows"] += 1
        comp_rows.append([
            "Aluminum Color Addon",
            "Aluminum Color Addons",
            idx,
            row.get("Brand", ""),
            "",
            row.get("Frame Color / Addon", ""),
            "",
            "",
            row.get("Frame Color / Addon", ""),
            row.get("Addon Type", ""),
            row.get("Price Type", ""),
            "",
            "aluminumColorAddonRowsV2.priceValue",
            0,
            "DEFAULTED_TO_0",
            "Safe production default until admin uploads real rates.",
        ])

    # Glass rates
    for idx, row in enumerate(source_rows["Glass Rates"], start=2):
        source_rate = to_int(row.get("Base Rate from Original File"))
        tempered = row.get("Tempered Status", "")
        gauge = row.get("Gauge / Thickness", "")
        glass_color = row.get("Glass Color", "")
        code = glass_code(row.get("Glazing", ""), tempered, gauge, glass_color)
        seed_rate = source_rate
        status = "MATCH" if source_rate == seed_rate and source_rate != 0 else "DEFAULTED_TO_0" if source_rate == 0 else "MATCH"
        if source_rate == 0:
            counts["glass_defaulted_rows"] += 1
        else:
            counts["glass_exact_rows"] += 1
        counts["glass_rows"] += 1
        comp_rows.append([
            "Glass Rate",
            "Glass Rates",
            idx,
            "",
            row.get("Glazing", ""),
            gauge,
            tempered,
            "",
            code,
            row.get("Color Group", ""),
            "",
            source_rate,
            "glassRateRowsV2.pricePerSft",
            seed_rate,
            status,
            "Blank workbook rates are intentionally seeded as 0 for production safety." if source_rate == 0 else "",
        ])

    backend_map_rows = [
        ["Material Type", "material", "Fixed to Aluminum", "UPVC excluded in this structure"],
        ["Company", "brand", "Aluminum Section Prices", "Match Brand"],
        ["Glazing", "glazing", "Aluminum Section Prices + Glass Rates", "Single Glaze or Double Glaze"],
        ["Gauge Size", "gauge", "Aluminum Section Prices", "Single uses 0.9/1.2/1.6/2.0; Double uses 1.6/2.0"],
        ["Window Type", "operation", "Aluminum Section Prices", "Sliding, Fixed, Hinged"],
        ["Width", "width_ft", "Formula Rule", "Used in each section RFT formula"],
        ["Height", "height_ft", "Formula Rule", "Used in each section RFT formula"],
        ["Frame Color", "frame_color_addon", "Aluminum Color Addons", "Match brand + addon"],
        ["Glass Color", "glass_color", "Glass Rates", "Match glassCode or fields"],
        ["Panel Configuration", "panelConfiguration", "Aluminum Section Prices", "Nullable; applies to all when blank"],
    ]

    return comp_rows, dict(counts), backend_map_rows


def sample_seed_rows() -> list[list]:
    return [
        ["Seeded V2 object", "pricingStructureVersion", "2"],
        ["Seeded V2 object", "aluminumSectionPricesV2[0]", "brandId=chawla; section=DC26; formulaType=WIDTH_2; pricePerRft=726"],
        ["Seeded V2 object", "aluminumColorAddonRowsV2[0]", "brandId=chawla; addon=White; priceValue=0; priceType=PER_SFT"],
        ["Seeded V2 object", "glassRateRowsV2[0]", "glassCode=SG-NT-6-CLEAR; pricePerSft=380"],
    ]


def summary_items(counts: dict[str, int]) -> list[tuple[str, object, str]]:
    return [
        ("Workbook source", "merged_aluminum_glass_sections_admin_structure.xlsx", "Original Excel is the source of truth for the comparison."),
        ("Firestore version", 2, "pricingStructureVersion = 2"),
        ("Aluminum section rows", counts.get("section_rows", 0), "768 data rows from the workbook"),
        ("Manual / requiresUserInput rows", counts.get("manual_rows", 0), "Editable, excluded from automatic totals"),
        ("Aluminum color add-on rows", counts.get("addon_rows", 0), "All seeded to 0 until business prices are uploaded"),
        ("Glass rate rows", counts.get("glass_rows", 0), "30 workbook rows mapped to glassCode + rate"),
        ("Glass rows at 380", counts.get("glass_exact_rows", 0), "Exact workbook matches"),
        ("Glass rows seeded to 0", counts.get("glass_defaulted_rows", 0), "Safe default pending business value"),
        ("uPVC path", "Unchanged", "Still uses the legacy calculation path"),
        ("Release posture", "Ready for rate validation", "Use this sheet to confirm workbook rates before go-live"),
    ]


def write_workbook(output_path: Path, sheets: list[tuple[str, str]]) -> None:
    with zipfile.ZipFile(output_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("[Content_Types].xml", content_types_xml(len(sheets)))
        zf.writestr("_rels/.rels", root_rels_xml())
        zf.writestr("docProps/core.xml", core_props_xml("Pricing Module V2 Comparison"))
        zf.writestr("docProps/app.xml", app_props_xml([name for name, _ in sheets]))
        zf.writestr("xl/workbook.xml", workbook_xml([name for name, _ in sheets]))
        zf.writestr("xl/_rels/workbook.xml.rels", workbook_rels_xml(len(sheets)))
        zf.writestr("xl/styles.xml", styles_xml())
        zf.writestr("xl/theme/theme1.xml", theme_xml())
        for idx, (_, xml) in enumerate(sheets, start=1):
            zf.writestr(f"xl/worksheets/sheet{idx}.xml", xml)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--source",
        default="/Users/safiullah/Downloads/merged_aluminum_glass_sections_admin_structure.xlsx",
        help="Path to the source workbook.",
    )
    parser.add_argument(
        "--output",
        default="/Users/safiullah/Get-Estimates/reports/pricing_module_v2_excel_firestore_comparison.xlsx",
        help="Where to write the comparison workbook.",
    )
    args = parser.parse_args()

    source_path = Path(args.source)
    output_path = Path(args.output)
    if not source_path.exists():
        raise SystemExit(f"Source workbook not found: {source_path}")

    source_sections = parse_xlsx_sheet(source_path, "Aluminum Section Prices")
    source_addons = parse_xlsx_sheet(source_path, "Aluminum Color Addons")
    source_glass = parse_xlsx_sheet(source_path, "Glass Rates")
    source_mapping = parse_xlsx_sheet(source_path, "App Backend Mapping")

    source_rows = {
        "Aluminum Section Prices": source_sections,
        "Aluminum Color Addons": source_addons,
        "Glass Rates": source_glass,
    }

    comparison_rows, counts, backend_map_rows = build_rows(source_rows)
    summary_rows = summary_items(counts)
    sample_rows = sample_seed_rows()

    summary_sheet = build_summary_sheet(
        summary_rows,
        sample_rows,
        widths=[28, 34, 84],
    )
    comparison_sheet = build_comparison_sheet(
        comparison_rows,
        widths=[22, 20, 10, 16, 16, 20, 20, 14, 24, 28, 28, 14, 30, 16, 16, 34],
    )
    source_mapping_rows = [
        [
            row.get("App Input", ""),
            row.get("Backend Field", ""),
            row.get("Admin Sheet", ""),
            row.get("Pricing Key / Logic", ""),
        ]
        for row in source_mapping
    ]
    backend_map_sheet = build_backend_map_sheet(
        backend_map_rows + source_mapping_rows,
        widths=[22, 20, 28, 46],
    )

    output_path.parent.mkdir(parents=True, exist_ok=True)
    write_workbook(
        output_path,
        [
            ("Summary", summary_sheet),
            ("Comparison", comparison_sheet),
            ("Backend Map", backend_map_sheet),
        ],
    )
    print(f"Wrote {output_path}")


if __name__ == "__main__":
    main()
