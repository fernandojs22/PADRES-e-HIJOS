// swift-tools-version: 6.0

import PackageDescription

let package = Package(
  name: "FamilyAuthorization",
  products: [.library(name: "FamilyAuthorization", targets: ["FamilyAuthorization"])],
  targets: [
    .target(name: "FamilyAuthorization"),
    .testTarget(name: "FamilyAuthorizationTests", dependencies: ["FamilyAuthorization"]),
  ]
)
