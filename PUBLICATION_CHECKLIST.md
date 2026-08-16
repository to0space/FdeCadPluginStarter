# Public Repository Checklist

发布或邀请候选人之前，至少确认：

- 仓库从空白历史创建，不来源于任何产品仓库的 fork、复制或历史过滤。
- 没有产品 submodule、内部 CLI、测试宿主、客户 DWG、真实测试数据或业务配置。
- 没有公司内部 NuGet 源、对象存储地址、域名、令牌、用户名或本机绝对路径。
- `git status --ignored` 中的 `.local/`、`.tools/`、`artifacts/`、`bin/` 和 `obj/` 均未提交。
- Git history、tags、release assets 和 Git LFS 中也没有内部内容。
- Autodesk DLL 未被提交或复制到 `artifacts/`。
- 公开构建产物只包含本仓库自行构建的 DLL、PDB 和 XML 文档文件。
- 在一台与内部开发环境无关的 Windows 电脑上完成最终验收。
