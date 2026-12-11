///|
test "trim spaces around structured spreadsheet fields" {
  let csv = " 场次 ,镜号,机位,灯光,分钟,备注\n A , 1 , 侧面 , 窗光 , 20 ,备注\n"
  match summarize(csv, "camera") {
    Ok(report) => assert_true(report.contains("侧面｜1 镜 · 20 分钟"))
    Err(_) => assert_true(false)
  }
}

///|
test "required field containing only whitespace is invalid" {
  let header = "场次,镜号,机位,灯光,分钟,备注\n"
  assert_eq(
    summarize(header + "A,1,   ,窗光,20,\n", "scene"),
    Err("记录 2：场次、镜号、机位及灯光不能为空"),
  )
}

///|
test "blank lines are skipped but explicit quoted empty records are kept" {
  assert_eq(parse_csv("a\n\n\"\"\r\n"), Ok([["a"], [""]]))
  assert_eq(parse_csv("a\n\"\""), Ok([["a"], [""]]))
  assert_eq(
    summarize("场次,镜号,机位,灯光,分钟,备注\n\"\"\n", "scene"),
    Err("记录 2：应有六列"),
  )
}

///|
test "distinct scene and shot pairs never collide on separator characters" {
  let header = "场次,镜号,机位,灯光,分钟,备注\n"
  let csv = header +
    "A,B\u0001C,侧面,窗光,20,\nA\u0001B,C,侧面,窗光,15,\n"
  match summarize(csv, "camera") {
    Ok(report) => assert_true(report.contains("侧面｜2 镜 · 35 分钟"))
    Err(_) => assert_true(false)
  }
}

///|
test "CSV quoting errors locate the logical record and field" {
  assert_eq(
    parse_csv("a,b\n甲,乙\n第3行,\"缺引号\n续行"),
    Err("CSV 记录 3、列 2：存在未闭合引号"),
  )
  assert_eq(
    parse_csv("a,b\n甲,\"正确引用\"多余"),
    Err("CSV 记录 2、列 2：引号位置有误"),
  )
}
