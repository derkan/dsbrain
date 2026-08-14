cask "dsbrain" do
  version "1.0.2"
  sha256 "a12f9b54648a34af6159c54cd720b41470c5d5de31c809d9ede52d872c9f07d5"

  url "https://github.com/derkan/dsbrain/releases/download/v#{version}/DSBrain-#{version}-macos-arm64.zip"
  name "DSBrain"
  desc "Menu bar controller for local ds4-server"
  homepage "https://github.com/derkan/dsbrain"

  depends_on macos: :ventura
  depends_on arch: :arm64

  app "DSBrain.app"

  zap trash: [
    "~/Library/Application Support/DSBrain",
  ]
end
