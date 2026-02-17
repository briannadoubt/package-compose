import Foundation

let composition = Composition(
    dependencies: [
        .package(url: "https://github.com/Alamofire/Alamofire.git", from: "5.10.2"),
        .package(url: "https://github.com/apple/swift-log.git", from: "1.5.4")
    ]
)