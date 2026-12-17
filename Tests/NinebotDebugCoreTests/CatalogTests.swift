import XCTest
#if canImport(CryptoKit)
import CryptoKit
#endif
@testable import NinebotDebugCore

final class CatalogTests: XCTestCase {
    func testModelMerge() {
        XCTAssertEqual(VehicleModelCatalog.displayName("2PDA000000000"), "MzMAX 2025 / MMAX2 110P")
        XCTAssertEqual(VehicleModelCatalog.displayName("0WDA00000000000"), "MzMIX 2024")
        XCTAssertEqual(VehicleModelCatalog.displayName("2PDD00000000000"), "Mz110 2025")
        XCTAssertEqual(VehicleModelCatalog.displayName("36DB00000000000"), "Fz3 110")
        XCTAssertEqual(VehicleModelCatalog.displayName("2VDA00000000000"), "MMAX110 Mk2")
        XCTAssertNil(VehicleModelCatalog.displayName("ZZZZ"))
    }

    func testCandidateFilter() {
        XCTAssertTrue(VehicleModelCatalog.isVehicleCandidate("0WDAB2422J3513"))
        XCTAssertTrue(VehicleModelCatalog.isVehicleCandidate("4LDA00000000000"))
        // iOS 广播名偶尔只有 14 位，也要能识别出 Mz3 30。
        XCTAssertEqual(VehicleModelCatalog.scanLabel("4LDA0000000000"), "Mz3 30 (4LDA)")
        XCTAssertEqual(VehicleModelCatalog.displayName("4LDA00000000000"), "Mz3 30")
        XCTAssertFalse(VehicleModelCatalog.isVehicleCandidate("NBNavi-1"))
        XCTAssertFalse(VehicleModelCatalog.isVehicleCandidate(""))
    }

    func testAutoProfile() {
        XCTAssertEqual(FirmwareLibrary.profile(forSerial: "0WDAB2422J3513"), FirmwareLibrary.mzMixV1)
        XCTAssertEqual(FirmwareLibrary.profile(forSerial: "4LDA00000000000"), FirmwareLibrary.mz3_30)
        XCTAssertEqual(FirmwareLibrary.profile(forSerial: "2PDE00000000000"), FirmwareLibrary.mzMix25)
        XCTAssertEqual(FirmwareLibrary.profile(forSerial: "2PDD00000000000"), FirmwareLibrary.mz110_25)
        XCTAssertEqual(FirmwareLibrary.profile(forSerial: "1RDF00000000000"), FirmwareLibrary.mmax2_110P)
        XCTAssertEqual(FirmwareLibrary.profile(forSerial: "0KDK00000000000"), FirmwareLibrary.f2z110Max)
        XCTAssertEqual(FirmwareLibrary.profile(forSerial: "36DC00000000000"), FirmwareLibrary.fz330)
        XCTAssertEqual(FirmwareLibrary.profile(forSerial: "36DB00000000000"), FirmwareLibrary.fz3_110)
        XCTAssertEqual(FirmwareLibrary.profile(forSerial: "0MDA00000000000"), FirmwareLibrary.cz90)
        XCTAssertEqual(FirmwareLibrary.profile(forSerial: "2vda00000000000"), FirmwareLibrary.mmax110Mk2)
        XCTAssertNil(FirmwareLibrary.profile(forSerial: "2PDA00000000000"))
        XCTAssertNil(FirmwareLibrary.profile(forSerial: "ZZZZ00000000000"))
    }
}

final class FirmwareLibraryTests: XCTestCase {
    func testAssetsPerProfile() {
        XCTAssertEqual(Set(FirmwareLibrary.profiles).count, 14)
        XCTAssertTrue(FirmwareLibrary.profiles.contains(FirmwareLibrary.mmax110Mk2))
        for profile in FirmwareLibrary.profiles {
            XCTAssertNotNil(FirmwareLibrary.stockAsset(for: profile))
            XCTAssertNotNil(FirmwareLibrary.stockSha256(for: profile))
            if profile == FirmwareLibrary.mmax110Mk2 {
                XCTAssertNil(FirmwareLibrary.speedAsset(for: profile))
                XCTAssertNil(FirmwareLibrary.speedSha256(for: profile))
                XCTAssertNil(FirmwareLibrary.tftAsset(for: profile))
                XCTAssertNil(FirmwareLibrary.rescueAsset(for: profile))
            } else {
                XCTAssertNotNil(FirmwareLibrary.speedAsset(for: profile))
                XCTAssertNotNil(FirmwareLibrary.speedSha256(for: profile))
            }
            XCTAssertNotNil(FirmwareLibrary.disEncryptedSize(for: profile))
        }
        XCTAssertNil(FirmwareLibrary.stockAsset(for: "未知"))
    }

    func testBuild84Firmware() throws {
        typealias Library = FirmwareLibrary
        let resources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("ios/NinebotDebug/Resources")
        for (profile, name, size) in [(Library.mmax110Mk2, "MMAX110_MK2_stock.bin", 434_656),
                                      (Library.f90m, "F90M_DIS_v2_5_11_stock.bin", 103_688),
                                      (Library.nzMix, "NZMIX_DIS_v314_stock.bin", 102_408)] {
            XCTAssertEqual(Library.stockAsset(for: profile), name)
            XCTAssertEqual(Library.disEncryptedSize(for: profile), size)
            let hash = try XCTUnwrap(Library.stockSha256(for: profile))
            XCTAssertTrue(Library.recommendedFirmwareLabel(sha256: hash, tft: false)?.contains("原厂") == true)
        }
        XCTAssertEqual(Library.nzMixBoostAsset, "NZMIX_DIS_ThirdParty_PurpleStrobe.bin")
        XCTAssertNotEqual(Library.nzMixBoostAsset, Library.speedAsset(for: Library.nzMix))
        XCTAssertEqual(Library.nzMixBoostSha256, "6066979f355701cf663248c2269c828cb62013d2e1369154fe588c48b19c8747")
        XCTAssertEqual(Library.operationProfileLabel(Library.nzMix), "NZMIX DIS V1.3.14")
        for (name, hash, size) in [
            (Library.mmax110Mk2StockAsset, Library.mmax110Mk2StockSha256, Library.mmax110Mk2EncryptedSize),
            (Library.f90mStockAsset, Library.f90mStockSha256, Library.f90mEncryptedSize),
            (Library.nzMixStockAsset, Library.nzMixStockSha256, Library.nzMixEncryptedSize),
            (Library.nzMixBoostAsset, Library.nzMixBoostSha256, Library.nzMixEncryptedSize),
            (Library.lightingFirmwareAsset, Library.lightingFirmwareSha256, Library.lightingFirmwareEncryptedSize)
        ] {
            let data = try Data(contentsOf: resources.appendingPathComponent(name))
            XCTAssertEqual(data.count, size, name)
            XCTAssertNotNil(Library.recommendedFirmwareLabel(sha256: hash.uppercased(), tft: false))
            XCTAssertNil(Library.recommendedFirmwareLabel(sha256: hash, tft: true))
            #if canImport(CryptoKit)
            XCTAssertEqual(SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined(), hash, name)
            #endif
        }
    }

    func testTFTProfiles() {
        XCTAssertTrue(FirmwareLibrary.hasTftFirmware(FirmwareLibrary.mzMixV1))
        XCTAssertTrue(FirmwareLibrary.hasTftFirmware(FirmwareLibrary.f2z110))
        XCTAssertTrue(FirmwareLibrary.hasTftFirmware(FirmwareLibrary.mz3_30))
        XCTAssertTrue(FirmwareLibrary.hasTftFirmware(FirmwareLibrary.mzMax2025))
        XCTAssertTrue(FirmwareLibrary.hasTftFirmware(FirmwareLibrary.fz330))
        XCTAssertTrue(FirmwareLibrary.hasTftFirmware(FirmwareLibrary.fz3_110))
        XCTAssertEqual(FirmwareLibrary.tftAsset(for: FirmwareLibrary.fz330), FirmwareLibrary.mz3TftStockAsset)
        XCTAssertEqual(FirmwareLibrary.tftAsset(for: FirmwareLibrary.fz3_110), FirmwareLibrary.mz3TftStockAsset)
        XCTAssertFalse(FirmwareLibrary.hasTftFirmware(FirmwareLibrary.f2z110Max))
        XCTAssertFalse(FirmwareLibrary.hasTftFirmware(FirmwareLibrary.cz90))
    }

    func testNewFirmwareVariants() {
        XCTAssertEqual(FirmwareLibrary.speedAsset(for: FirmwareLibrary.nzMix), FirmwareLibrary.nzMixDisplayAsset)
        XCTAssertEqual(FirmwareLibrary.stockAsset(for: FirmwareLibrary.fz3_110), FirmwareLibrary.fz3StockAsset)
        XCTAssertEqual(FirmwareLibrary.speedAsset(for: FirmwareLibrary.f90m), FirmwareLibrary.f90mSpeedAsset)
        XCTAssertEqual(FirmwareLibrary.mzMixPowerPanelEncryptedSize, 1_796_400)
        XCTAssertEqual(FirmwareLibrary.mzMixPowerPanelSha256,
                       "5d0d1864988425474c3e712601915f7e7b07e0c43cdfce8267c58a31862a8310")
    }

    func testThirdPartyFlag() {
        XCTAssertTrue(FirmwareLibrary.isThirdPartySpeedProfile(FirmwareLibrary.mmax2_110P))
        XCTAssertTrue(FirmwareLibrary.isThirdPartySpeedProfile(FirmwareLibrary.mzMix25))
        XCTAssertTrue(FirmwareLibrary.isThirdPartySpeedProfile(FirmwareLibrary.mz110_25))
        XCTAssertFalse(FirmwareLibrary.isThirdPartySpeedProfile(FirmwareLibrary.mzMixV1))
        XCTAssertFalse(FirmwareLibrary.isThirdPartySpeedProfile(FirmwareLibrary.f2z110))
        XCTAssertFalse(FirmwareLibrary.isThirdPartySpeedProfile(FirmwareLibrary.fz330))
        XCTAssertTrue(FirmwareLibrary.isThirdPartySpeedProfile(FirmwareLibrary.cz90))
        XCTAssertTrue(FirmwareLibrary.isThirdPartySpeedProfile(FirmwareLibrary.mzMax2025))
        XCTAssertTrue(FirmwareLibrary.isThirdPartySpeedProfile(FirmwareLibrary.nzMix))
        XCTAssertTrue(FirmwareLibrary.isThirdPartySpeedProfile(FirmwareLibrary.f90m))
    }

    func testLightingSettingsScope() {
        XCTAssertTrue(FirmwareLibrary.hasLightingSettings(FirmwareLibrary.mzMixV1))
        XCTAssertFalse(FirmwareLibrary.hasLightingSettings(FirmwareLibrary.fz330))
        // 上游 v2.9.0 的 MZMIX2024 灯效固件 v14。
        XCTAssertEqual(FirmwareLibrary.lightingFirmwareEncryptedSize, 392_968)
        XCTAssertEqual(FirmwareLibrary.lightingFirmwareSha256,
                       "17aa57aea3f6c1460d5287d249ea969ec3fc9bc8e2cbdb861e5659959077669a")
    }

    func testMz110ReusesMzMIX25Assets() {
        XCTAssertEqual(FirmwareLibrary.stockAsset(for: FirmwareLibrary.mz110_25),
                       FirmwareLibrary.mzMix25StockAsset)
        XCTAssertEqual(FirmwareLibrary.speedAsset(for: FirmwareLibrary.mz110_25),
                       FirmwareLibrary.mzMix25SpeedAsset)
        XCTAssertEqual(FirmwareLibrary.stockSha256(for: FirmwareLibrary.mz110_25),
                       FirmwareLibrary.mzMix25StockSha256)
        XCTAssertEqual(FirmwareLibrary.speedSha256(for: FirmwareLibrary.mz110_25),
                       FirmwareLibrary.mzMix25SpeedSha256)
        XCTAssertEqual(FirmwareLibrary.disEncryptedSize(for: FirmwareLibrary.mz110_25),
                       FirmwareLibrary.mzMix25EncryptedSize)
        // MZ110 无 TFT / 救砖资产。
        XCTAssertFalse(FirmwareLibrary.hasTftFirmware(FirmwareLibrary.mz110_25))
        XCTAssertNil(FirmwareLibrary.rescueAsset(for: FirmwareLibrary.mz110_25))
    }

    func testLabels() {
        XCTAssertEqual(
            FirmwareLibrary.recommendedFirmwareLabel(sha256: FirmwareLibrary.disStockSha256, tft: false),
            "DIS 原厂 v601"
        )
        XCTAssertEqual(
            FirmwareLibrary.recommendedFirmwareLabel(sha256: FirmwareLibrary.tftStockSha256, tft: true),
            "TFT 原厂 v341"
        )
        XCTAssertEqual(
            FirmwareLibrary.recommendedFirmwareLabel(sha256: FirmwareLibrary.f2z110TftSha256, tft: true),
            "F2z 110 TFT v342"
        )
        XCTAssertEqual(
            FirmwareLibrary.recommendedFirmwareLabel(sha256: FirmwareLibrary.mzMixPowerPanelSha256, tft: true),
            "MZMIX2024 TFT 电压·电流·功率 v17"
        )
        XCTAssertEqual(
            FirmwareLibrary.recommendedFirmwareLabel(sha256: FirmwareLibrary.nzMixDisplaySha256, tft: false),
            "NZMIX DIS V1.3.14 第三方显示固件"
        )
        XCTAssertNil(FirmwareLibrary.recommendedFirmwareLabel(sha256: "deadbeef", tft: false))
    }

    func testRemovedTFT() {
        XCTAssertTrue(FirmwareLibrary.isRemovedTftFirmware(
            sha256: "118da1b5c89878569c3b4229da0189fb0aa76cfa2024732cd48f87e06ab3772b"
        ))
        XCTAssertFalse(FirmwareLibrary.isRemovedTftFirmware(sha256: FirmwareLibrary.tftStockSha256))
    }
}
