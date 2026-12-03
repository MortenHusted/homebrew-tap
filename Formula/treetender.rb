class Treetender < Formula
  desc "Resource accounting and lifecycle coordination for Git workspaces"
  homepage "https://github.com/MortenHusted/treetender"
  url "https://github.com/MortenHusted/treetender/archive/refs/tags/v0.4.1.tar.gz"
  sha256 "0363857f882908e3cad87e8151e33346b7be7d769b0d8e5404049efabb89cd2b"
  license "MIT"
  head "https://github.com/MortenHusted/treetender.git", branch: "main"

  depends_on "rust" => :build
  depends_on "git"

  def install
    system "cargo", "install", *std_cargo_args
    pkgshare.install "examples", "docs"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/treetender --version")
    schema = shell_output("#{bin}/treetender --json agent schema")
    assert_match "treetender-cli/v1", schema
    assert_match "unregister", schema
    assert_match "reconcile", schema
    assert_match "shim status", schema
    system "git", "init", "--initial-branch=main", "workspace"
    system bin/"treetender", "--repo", testpath/"workspace", "init"
    assert_path_exists testpath/"workspace/treetender.toml"
    (testpath/"workspace/treetender.toml").unlink
    (testpath/"workspace/treetender.toml").write <<~TOML
      version = 1
      [[resources]]
      id = "test-database"
      kind = "data"
      target = "mysql:local/example-lane"
      description = "Formula inventory fixture"
      manager = "External scripts"
    TOML
    system bin/"treetender", "--repo", testpath/"workspace", "--state-dir", testpath/"state", "register"
    status_command = "#{bin}/treetender --repo #{testpath}/workspace --state-dir #{testpath}/state"
    status = JSON.parse(shell_output("#{status_command} --json status"))
    assert_empty status.fetch("result").fetch("resources")
    assert_empty status.fetch("result").fetch("observations")
    assert_empty status.fetch("result").fetch("issues")
    assert_equal "External scripts", status.dig("result", "declarations", "resources", 0, "manager")
  end
end
