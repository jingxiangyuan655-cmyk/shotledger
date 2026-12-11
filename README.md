# 镜单 ShotLedger
把学生剧组的线性分镜表做成现场可扫读的排拍清单。CSV 解析、校验、归类、工时累计和 Markdown 渲染使用 MoonBit；Node.js 仅处理本地文件、命令参数和错误输出。不上传素材，也不依赖模型运行。

## 使用
准备 MoonBit 和 Node.js。CSV 须为 UTF-8，表头按示例填写。
```sh
moon test --target js
moon run . --target js -- examples/shotlist.csv camera
moon run . --target js -- examples/shotlist.csv light > light-list.md
```

分组：`scene`（默认）、`camera`、`light`。每组保持输入顺序；工时是镜头估算相加，不含转场及搭撤灯。镜号只要求同场次内唯一。CSV 可含双引号字段、逗号、引号转义和换行。推荐用表格软件导出 UTF-8 CSV，不要把真实未公开剧组材料放进公开仓库。

## 样例与许可
样例是虚构剧组数据。原型由 AI 协助实现与测试。目前不支持在线协作、自动优化排期或安全生产审批。

[MIT](LICENSE)
