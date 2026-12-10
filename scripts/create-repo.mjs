// 建空仓库（幂等：已存在时视为成功）。仅供 scripts/publish.ps1 调用。
// 环境变量：GH_TOKEN、GH_NAME（默认 fitmark）、GH_DESC
const token = process.env.GH_TOKEN;
const name = process.env.GH_NAME || "fitmark";
const desc = process.env.GH_DESC || "Local-first fitness tracker: one-screen budget vs burn, plans from your own logs, barbell-path motion analysis. Offline and open source.";

if (!token) {
  console.error("缺少 GH_TOKEN：设置环境变量或给 publish.ps1 传 -Token");
  process.exitCode = 2;
} else {
  const res = await fetch("https://api.github.com/user/repos", {
    method: "POST",
    headers: {
      authorization: `Bearer ${token}`,
      accept: "application/vnd.github+json",
      "content-type": "application/json",
      "user-agent": "fitmark-publish",
    },
    body: JSON.stringify({ name, description: desc, private: false, has_issues: true, has_wiki: false }),
  });

  const body = await res.json().catch(() => ({}));
  if (res.status === 201) {
    console.log(`created ${body.full_name} → ${body.html_url}`);
  } else if (res.status === 422) {
    console.log(`exists ${name}（继续推送）`);
  } else {
    console.error(`建仓库失败：HTTP ${res.status} ${body.message || ""}`);
    console.error("fine-grained token 需要 Account permissions → Administration: Read and write；");
    console.error("或者先在网页建一个空仓库，再只跑 git push。");
    process.exitCode = 1;
  }
}
