///|
fn parse_csv(input : String) -> Result[Array[Array[String]], String] {
  let rows : Array[Array[String]] = []
  let mut row : Array[String] = []
  let mut cell = ""
  let mut mode = 0
  let mut skip_lf = false
  let mut first = true
  for ch in input {
    if first && ch == '﻿' {
      first = false
      continue
    }
    first = false
    if skip_lf && ch == '\n' {
      skip_lf = false
      continue
    }
    skip_lf = false
    if mode == 1 {
      if ch == '"' {
        mode = 2
      } else {
        cell = cell + ch.to_string()
      }
      continue
    }
    if mode == 2 && ch == '"' {
      cell = cell + "\""
      mode = 1
      continue
    }
    if ch == ',' || ch == '\n' || ch == '\r' {
      let quoted = mode == 2
      row.push(cell)
      cell = ""
      mode = 0
      if ch != ',' {
        if row.length() != 1 || row[0] != "" || quoted {
          rows.push(row)
        }
        row = []
        skip_lf = ch == '\r'
      }
      continue
    }
    if ch == '"' && mode == 0 && cell == "" {
      mode = 1
      continue
    }
    if mode == 2 || ch == '"' {
      return Err(
        "CSV 记录 \{rows.length() + 1}、列 \{row.length() + 1}：引号位置有误",
      )
    }
    cell = cell + ch.to_string()
  }
  if mode == 1 {
    return Err(
      "CSV 记录 \{rows.length() + 1}、列 \{row.length() + 1}：存在未闭合引号",
    )
  }
  if cell != "" || row.length() > 0 || mode == 2 {
    row.push(cell)
    rows.push(row)
  }
  Ok(rows)
}

///|
fn parse_minutes(value : String) -> Int32 {
  let mut total = 0
  for ch in value {
    let n = ch.to_int() - '0'.to_int()
    if n < 0 || n > 9 {
      return -1
    }
    total = total * 10 + n
    if total > 1440 {
      return -1
    }
  }
  if total > 0 {
    total
  } else {
    -1
  }
}

///|
fn inline(value : String) -> String {
  let mut clean = ""
  for ch in value {
    if ch == '\n' || ch == '\r' {
      clean = clean + " "
    } else {
      match ch {
        '\\' | '`' | '*' | '_' | '[' | ']' | '<' | '>' | '#' | '!' | '|' | '~' | '&' =>
          clean = clean + "\\" + ch.to_string()
        _ => clean = clean + ch.to_string()
      }
    }
  }
  clean
}

///|
fn summarize(csv : String, mode : String) -> Result[String, String] {
  let rows = match parse_csv(csv) {
    Ok(rows) => rows
    Err(err) => return Err(err)
  }
  if rows.length() < 2 {
    return Err("请提供表头和至少一个镜头")
  }
  let expected = ["场次", "镜号", "机位", "灯光", "分钟", "备注"]
  if rows[0].map(value => value.trim().to_owned()) != expected {
    return Err("表头须为：场次,镜号,机位,灯光,分钟,备注")
  }
  let groups : Array[String] = []
  let entries : Array[Array[String]] = []
  let mins : Array[Int32] = []
  let seen : Map[(String, String), Bool] = Map([])
  let mut total = 0
  let mut line = 1
  for raw in rows {
    if line == 1 {
      line = line + 1
      continue
    }
    if raw.length() != 6 {
      return Err("记录 \{line}：应有六列")
    }
    let row = raw.map(value => value.trim().to_owned())
    if row[0] == "" || row[1] == "" || row[2] == "" || row[3] == "" {
      return Err(
        "记录 \{line}：场次、镜号、机位及灯光不能为空",
      )
    }
    let n = parse_minutes(row[4])
    if n < 1 {
      return Err("记录 \{line}：分钟须为 1–1440 的整数")
    }
    let identity = (row[0], row[1])
    if seen.contains(identity) {
      return Err("记录 \{line}：同场次镜号重复")
    }
    seen[identity] = true
    let group = match mode {
      "scene" => row[0]
      "camera" => row[2]
      "light" => row[3]
      _ => return Err("分组可选 scene、camera、light")
    }
    let mut slot = -1
    let mut i = 0
    for existing in groups {
      if existing == group {
        slot = i
        break
      }
      i = i + 1
    }
    if slot == -1 {
      slot = groups.length()
      groups.push(group)
      entries.push([])
      mins.push(0)
    }
    let note = if row[5] == "" { "" } else { "｜备注：" + inline(raw[5]) }
    entries[slot].push(
      "- \{inline(row[0])} / \{inline(row[1])}｜机位：\{inline(row[2])}｜灯光：\{inline(row[3])}｜\{n} 分钟\{note}\n",
    )
    mins[slot] = mins[slot] + n
    total = total + n
    line = line + 1
  }
  let mut report = "# 镜单 ShotLedger\n\n共 \{seen.length()} 镜，预计 \{total} 分钟（不含换景、转场和休息）。\n"
  for i = 0; i < groups.length(); i = i + 1 {
    report = report +
      "\n## \{inline(groups[i])}｜\{entries[i].length()} 镜 · \{mins[i]} 分钟\n\n"
    for entry in entries[i] {
      report = report + entry
    }
  }
  Ok(report)
}

///|
extern "js" fn cli_help_requested() -> Bool =
  #| () => process.argv[2] === "--help" || process.argv[2] === "-h"

///|
extern "js" fn cli_mode() -> String =
  #| () => process.argv[3] || "scene"

///|
extern "js" fn cli_input() -> String =
  #| () => {
  #|   const filename = process.argv[2];
  #|   try {
  #|     return "\u0000" + require("node:fs").readFileSync(!filename || filename === "-" ? 0 : filename, "utf8");
  #|   } catch (error) {
  #|     return "无法读取 CSV：" + (filename || "标准输入") + "（" + (error.code || "读取失败") + "）";
  #|   }
  #| }

///|
extern "js" fn cli_fail(message : String) -> Unit =
  #| (message) => { console.error(message); process.exitCode = 2 }

///|
fn main {
  if cli_help_requested() {
    println("用法：moon run . --target js -- <分镜.csv|-> [scene|camera|light]")
    println("scene = 按场次（默认）；camera = 按机位；light = 按灯光")
    return
  }
  let input = cli_input()
  if !input.has_prefix("\u0000") {
    cli_fail(input)
    return
  }
  match summarize(input[1:].to_owned(), cli_mode()) {
    Ok(report) => println(report)
    Err(message) => cli_fail(message)
  }
}

///|
test "CSV quotes, commas, and newlines" {
  let result = parse_csv(
    "a,b\r\n\"甲,乙\",\"她说\"\"走\"\"\n然后走了\"\r\n",
  )
  assert_eq(
    result,
    Ok([["a", "b"], ["甲,乙", "她说\"走\"\n然后走了"]]),
  )
}

///|
test "Reject duplicate IDs for same scene, never confuse across scenes" {
  let header = "场次,镜号,机位,灯光,分钟,备注\n"
  assert_eq(
    summarize(
      header + "A,1,侧面,窗光,20,\nA,1,正面,顶光,15,\n",
      "scene",
    ),
    Err("记录 3：同场次镜号重复"),
  )
  let result = summarize(
    header + "A,1,侧面,窗光,20,\nB,1,侧面,窗光,15,\n",
    "camera",
  )
  match result {
    Ok(report) => assert_true(report.contains("侧面｜2 镜 · 35 分钟"))
    Err(_) => assert_true(false)
  }
}

///|
test "Reject invalid runtime estimate" {
  assert_eq(parse_minutes("0"), -1)
  assert_eq(parse_minutes("9999999999"), -1)
  assert_eq(parse_minutes("2.5"), -1)
  assert_eq(parse_minutes("25"), 25)
}


///|
test "Preserve literal Markdown in scene names and notes" {
  assert_eq(inline("A_[取景] <灯>\n*重要*"), "A\\_\\[取景\\] \\<灯\\> \\*重要\\*")
}
