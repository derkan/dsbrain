cask "dsbrain" do
  version "1.0.2"
  sha256 "d16762ad934f9f571adcecf37fce769773e696fc9cf3cae5ed625a5b463e37ac"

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
