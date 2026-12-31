import Foundation

/// MobileGestalt 键：`plain` 为明文名，`hash` 为 iOS 27.3 上 CacheExtra 实际使用的混淆键。
/// 混淆算法：base64(md5("MGCopyAnswer" + plain)) 去掉末尾 "=="。
/// 数据来源：PoomSmart/MGKeys（MIT）。
struct MGKey: Identifiable, Hashable {
    let plain: String
    let hash: String
    var id: String { hash }
}

enum MGKeys {

    // MARK: - 硬件身份（服务器/激活判断"你是不是 18 Pro Max"的核心）

    static let productType            = MGKey(plain: "ProductType", hash: "h9jDsbgj7xIVeIQ8S3/X3Q")
    static let targetSubType          = MGKey(plain: "TargetSubType(板号串)", hash: "oYicEKzVTz4/CxxE05pEgQ")
    static let hardwarePlatform       = MGKey(plain: "HardwarePlatform(CPU)", hash: "5pYKlGnYYBzGvAlIU8RjEQ")
    static let hwModelStr             = MGKey(plain: "HWModelStr", hash: "/YYygAofPDbhrwToVsXdeA")
    static let hwModelUniqueStr       = MGKey(plain: "HWModelUniqueStr", hash: "GGIIDN/ANr8X2WrgS6nBYQ")
    static let boardId                = MGKey(plain: "BoardId", hash: "0uthiXrHZ212KvcJizKHEw")
    static let chipId                 = MGKey(plain: "ChipID", hash: "566JrJVMlDfnslGpwUzNlQ")
    static let modelNumber            = MGKey(plain: "ModelNumber", hash: "D0cJ8r7U5zve6uA6QbOiLA")
    static let regulatoryModelNumber  = MGKey(plain: "RegulatoryModelNumber", hash: "97JDvERpVwO+GHtthIh7hA")
    static let physicalHardwareName   = MGKey(plain: "PhysicalHardwareNameString", hash: "bbtR9jQx50Fv5Af/affNtA")
    static let thinningProductType    = MGKey(plain: "ThinningProductType", hash: "0+nc/Udy4WNG8S+Q7a/s1A")

    // MARK: - 机型描述 / 商品名

    static let marketingProductName   = MGKey(plain: "MarketingProductName", hash: "j9Th5smJpdztHwc+i39zIg")
    static let productName            = MGKey(plain: "ProductName", hash: "ivIu8YTDnBSrYv/SN4G8Ag")
    static let marketingDeviceFamily  = MGKey(plain: "MarketingDeviceFamilyName", hash: "vme9Buk6XiWFCXoHApxNFA")
    static let productTypeDescUser    = MGKey(plain: "ProductTypeDescForUserVisibility", hash: "G91h5IuJvXISeyngNFqEpg")
    static let productTypeDescAudio   = MGKey(plain: "ProductTypeDescForAudio", hash: "+1TeoctsaQC55zwHZ6MESg")
    static let productTypeDescPower   = MGKey(plain: "ProductTypeDescForPowerPerf", hash: "GEsznZwAYGOa1a67QU1Uew")
    static let hwModelDescUser        = MGKey(plain: "HWModelDescriptionForUserVisibility", hash: "ZGraRMW0TsxCvONeeJ5C2w")
    static let hwModelDescAudio       = MGKey(plain: "HWModelDescriptionForAudio", hash: "dW5fpt/6HhaTbnK/UqL6cA")
    static let hwModelDescPower       = MGKey(plain: "HWModelDescriptionForPowerPerf", hash: "b4e7mEbjqfewD6oXmo9U5g")
    static let hwModelDescTesting     = MGKey(plain: "HWModelDescriptionForAutomatedTesting", hash: "oQNDePXjSD1z7W0ddqt9tg")
    static let hwModelDescAnalytics   = MGKey(plain: "HWModelDescriptionForAnalytics", hash: "uCIk6n9Am5fsV2cTjhqFQw")
    static let hwModelDescCamera      = MGKey(plain: "HWModelDescriptionForCamera", hash: "yAfB6E2v0++rHtdW7SDg8w")
    static let subProductType         = MGKey(plain: "SubProductType", hash: "GqAdWRLnC7oYQrNYF48VYA")
    static let productTypeDescTesting = MGKey(plain: "ProductTypeDescForAutomatedTesting", hash: "MKE8hwsOxxRCtwBk2aDBZA")
    static let productTypeDescAnalytics = MGKey(plain: "ProductTypeDescForAnalytics", hash: "xNN67KktpWp7syTT3S1BFA")
    static let cameraProductType      = MGKey(plain: "ProductTypeForCamera", hash: "myx96YOqBSDzLwljSYWBiQ")
    static let compatibleAppVariants  = MGKey(plain: "CompatibleAppVariants", hash: "VuGdqp8UBpi9vPWHlPluVQ")
    static let marketingName          = MGKey(plain: "marketing-name", hash: "Z/dqyWS6OZTRy10UcmUAhw")
    static let marketingSocName       = MGKey(plain: "marketing-soc-name", hash: "Z06ZMtQY6G3kKrC7fs/gOA")
    static let deviceName             = MGKey(plain: "DeviceName", hash: "rkqlwPcRHwixY4gapPjanw")
    static let deviceSubBrand         = MGKey(plain: "DeviceSubBrand", hash: "wtUF1NceYeLT6IHovZvocw")
    static let itunesFamilyID         = MGKey(plain: "iTunesFamilyID", hash: "1qJmMHedWOh43VwRKPdDrw")

    // MARK: - 区域 / 销售身份

    static let regionCode             = MGKey(plain: "RegionCode", hash: "h63QSdBCiT/z0WU6rdQv6Q")
    static let regionInfo             = MGKey(plain: "RegionInfo", hash: "zHeENZu+wbg7PUprwNwBWg")
    static let regionInfoSysconfig    = MGKey(plain: "RegionInfoFromSysconfig", hash: "yK+xavymRGZ3xWc1tb8XDg")
    static let countryOfOrigin        = MGKey(plain: "CountryOfOrigin", hash: "gizLvTWx1sMUYQ9EYr/N4g")
    static let greenTea               = MGKey(plain: "green-tea", hash: "iyfxmLogGVIaH7aEgqwcIA")
    static let notGreenTea            = MGKey(plain: "not-green-tea", hash: "4snMZS8LJkSctKypt2m+xA")

    // MARK: - 结构字段（只读/保持）

    static let deviceClass            = MGKey(plain: "DeviceClass", hash: "+3Uf0Pm5F8Xy7Onyvko0vA")
    static let deviceClassNumber      = MGKey(plain: "DeviceClassNumber", hash: "mtrAoWJ3gsq+I90ZnQ0vQw")
    static let deviceVariant          = MGKey(plain: "DeviceVariant", hash: "SvI9oDkzw4XJFd+dKen/2Q")
    static let supportedDeviceFamilies = MGKey(plain: "SupportedDeviceFamilies", hash: "9MZ5AdH43csAUajl/dU+IQ")
    static let productVersion         = MGKey(plain: "ProductVersion", hash: "qNNddlUK+B/YlooNoymwgA")
    static let productVersionExtra    = MGKey(plain: "ProductVersionExtra", hash: "P5Go9WVVA604m7rKhbVndw")
    static let artworkTraits          = MGKey(plain: "ArtworkTraits", hash: "oPeik/9e8lQWMszEjbPzng")

    // MARK: - AI / Siri 能力

    static let siriMode                     = MGKey(plain: "SiriMode", hash: "a3n5T9sFtlyQ74NEp9ESxg")
    static let supportsGenerativeModels     = MGKey(plain: "DeviceSupportsGenerativeModelSystems", hash: "A62OafQ85EJAiiqKn4agtg")
    static let onDeviceSiriCapability       = MGKey(plain: "OnDeviceSiriCapability", hash: "O/7gbXWA5X2IRPVtDRU+bw")
    static let siriOfflineCapability        = MGKey(plain: "SiriOfflineCapability", hash: "ZeeiT4Cdn8HNANoqroPEAA")
    static let supportsSiriSpeaks           = MGKey(plain: "DeviceSupportsSiriSpeaks", hash: "PTQ+ABwag03BwO/CKvIK/A")
    static let supportsSiriSpokenMessages   = MGKey(plain: "DeviceSupportsSiriSpokenMessages", hash: "0AJUv/uYPsRiZNGpWJ7zfg")
    static let supportsSiriHub              = MGKey(plain: "DeviceSupportsSiriHub", hash: "waGD2UTpntjbDXD1r3oALQ")
    static let supportsAlwaysListening      = MGKey(plain: "DeviceSupportsAlwaysListening", hash: "U+73bmG4kBGj6kpreQXUTQ")
    static let supportsAlwaysListeningHeySiri = MGKey(plain: "DeviceSupportsAlwaysListeningHeySiri", hash: "TusANsf9Lfe3P/9fIXXSrQ")
    static let supportsRaiseToSpeak         = MGKey(plain: "DeviceSupportsRaiseToSpeak", hash: "4D8XW4YwJI7QvyPhv1TEdw")

    // MARK: - AI 扩展能力（来源：GestaltX Capabilities.swift）

    static let audioIntelligence     = MGKey(plain: "AudioIntelligence", hash: "rb2tKZxlj0Gm2tBmUQSLqQ")
    static let personalTranslator    = MGKey(plain: "PersonalTranslator", hash: "M1n2sAqf33NAOgZRGxQYBA")
    static let photosCleanUp         = MGKey(plain: "PhotosCleanUp", hash: "XNCjqOupLM/S8fNyxRNQTA")
    static let handwritingSynthesis  = MGKey(plain: "HandwritingSynthesis", hash: "YgYIIViDt1kgzyIsIV61vA")
    /// 设备专属的 On-Device Siri 能力类型：GestaltX 不提供强制 enable（只允许保留/恢复原值/移除），乱写可能损坏 AI Siri 界面
    static let onDeviceSiriType      = MGKey(plain: "OnDeviceSiriCapabilityType", hash: "K/R1GfGfCkXvEhaPS2Vrng")
    /// 位于 CacheData 二进制槽位的 WAPI 布尔（不是 CacheExtra）
    static let wapi                  = MGKey(plain: "wapi", hash: "hiHut/WR+B9Lx/vd0WyeNg")

    // MARK: - 显示 / 交互能力

    static let supportsDynamicIsland    = MGKey(plain: "DeviceSupportsDynamicIsland", hash: "YlEtTtHlNesRBMal1CqRaA")
    static let supportsAlwaysOnDisplay  = MGKey(plain: "DeviceSupportsAlwaysOnDisplay", hash: "2OOJf1VhaM7NxfRok3HbWQ")
    static let supportsAODVibrancy      = MGKey(plain: "DeviceSupportsAODVibrancy", hash: "ykpu7qyhqFweVMKtxNylWA")
    static let supportsAlwaysOnTime     = MGKey(plain: "DeviceSupportsAlwaysOnTime", hash: "j8/Omm6s1lsmTDFsXjsBfA")
    static let supportsTapToWake        = MGKey(plain: "DeviceSupportsTapToWake", hash: "yZf3GTRMGTuwSV/lD7Cagw")
    static let supports80ChargeLimit    = MGKey(plain: "DeviceSupports80ChargeLimit", hash: "37NVydb//GP/GrhuTN+exg")
    static let supportsLandscapeFaceID  = MGKey(plain: "DeviceSupportsLandscapeFaceID", hash: "eP/CPXY0Q1CoIqAWn/J97g")
    static let supportsThunderbolt      = MGKey(plain: "DeviceSupportsThunderbolt", hash: "4ec+Q3FdQ1N0HeNpOPsmfA")
    static let supportsLowLatency       = MGKey(plain: "DeviceSupportsLowLatency", hash: "1CFbwvaGHR/89vDu2VjnpQ")
    static let supportsTwilight         = MGKey(plain: "DeviceSupportsTwilight", hash: "1Bk5Dr0hTb0bYXl04068MQ")
    static let supportsEnhancedMultitask = MGKey(plain: "DeviceSupportsEnhancedMultitasking", hash: "qeaj75wk3HF4DwQ8qbIi7g")
    static let supportsCollisionSOS     = MGKey(plain: "DeviceSupportsCollisionSOS", hash: "HCzWusHQwZDea6nNhaKndw")

    // MARK: - 显示 / 设备扩展能力（来源：GestaltX Capabilities.swift 全表）

    static let supportsAODHighLuminance = MGKey(plain: "DeviceSupportsAODHighLuminance", hash: "7brdL5xrEUWnlF9C0kdg5A")
    static let supportsAODFlipbook      = MGKey(plain: "DeviceSupportsAODFlipbook", hash: "aoJSd/MXk7M40NgXTM6x+g")
    static let aodFlipbookCount         = MGKey(plain: "AODFlipbookCount", hash: "qqrspu7CpuPdZwSDxNY+Fg")
    static let parallaxCapability       = MGKey(plain: "UIParallaxCapability", hash: "UIParallaxCapability")
    static let supportsHDRPhotoDisplay  = MGKey(plain: "DeviceSupportsHDRPhotoDisplay", hash: "a1r7npIrhXsZ7SmKRKC1eA")
    static let supportsPWM              = MGKey(plain: "DeviceSupportsPWM", hash: "6IejgN+1Fmu5/QrZFOIeNw")
    static let supportsDisplayPort      = MGKey(plain: "DeviceSupportsDisplayPort", hash: "CoWnN4xo783YGn4wLrUatA")
    static let supportsLiquidGlass      = MGKey(plain: "DeviceSupportsLiquidGlassLowPower", hash: "SAGvsp6O6kAQ4fEfDJpC4Q")
    static let supportsBootChime        = MGKey(plain: "DeviceSupportsBootChime", hash: "QHxt+hGLaBPbQJbXiUJX3w")
    static let supportsCameraControl    = MGKey(plain: "DeviceSupportsCameraControl", hash: "CwvKxM2cEogD3p+HYgaW0Q")
    static let supportsCameraControlSettings = MGKey(plain: "DeviceSupportsCameraControlSettings", hash: "oOV1jhJbdV3AddkcCg0AEA")
    static let supportsActionButton     = MGKey(plain: "DeviceSupportsActionButton", hash: "cT44WE1EohiwRzhsZ8xEsw")
    static let supportsAudioMix         = MGKey(plain: "DeviceSupportsAudioMix", hash: "aVL5GE3tx0LSCI/ErfrJGA")
    static let supportsSpatialFaceTimeAudio = MGKey(plain: "DeviceSupportsSpatialFaceTimeAudio", hash: "/EVOCjM/Nmb2roP5ebtEFA")
    static let supportsPencil           = MGKey(plain: "DeviceSupportsApplePencil", hash: "yhHcB0iH0d1XzPO/CFd3ow")
    static let ipadAppCompatibility     = MGKey(plain: "iPadAppCompatibility(SupportedDeviceFamilies)", hash: "9MZ5AdH43csAUajl/dU+IQ")
    static let internalFeatures         = MGKey(plain: "AppleInternalFeatures", hash: "EqrsVvjcYDdxHBiQmGhAWw")
    static let internalSettingsBundle   = MGKey(plain: "InternalSettingsBundle", hash: "Oji6HRoPi7rH7HPdWVakuw")

    // MARK: - 绝不要改（硬件/安全绑定）

    static let uniqueDeviceID           = MGKey(plain: "UniqueDeviceID", hash: "re6Zb+zwFKJNlkQTUeT+/w")
    static let serialNumber             = MGKey(plain: "SerialNumber", hash: "VasUgeSzVyHdB27g2XpN0g")
    static let imei                     = MGKey(plain: "InternationalMobileEquipmentIdentity", hash: "xRyzf9zFE/ycr/wJPweZvQ")
    static let uniqueChipID             = MGKey(plain: "UniqueChipID", hash: "TF31PAB6aO8KAbPyNKSxKA")
    static let attestationUDID          = MGKey(plain: "AttestationUniqueDeviceID", hash: "0KHhsv2F/BGA9AppFljmKg")
    static let screenSerial             = MGKey(plain: "ScreenSerialNumber", hash: "0D3qCmmfJ/i1mpmjOsV7EA")
    static let batterySerial            = MGKey(plain: "BatterySerialNumber", hash: "DcQNvnO5Uhpc1jjGIrzyng")

    // MARK: - 分组（给 UI / 编辑器用）

    static let identityGroup: [MGKey] = [
        productType, targetSubType, hardwarePlatform, hwModelStr, hwModelUniqueStr, boardId, chipId,
        modelNumber, regulatoryModelNumber, physicalHardwareName, thinningProductType, cameraProductType,
    ]

    static let descriptionGroup: [MGKey] = [
        marketingProductName, productName, marketingDeviceFamily,
        productTypeDescUser, productTypeDescAudio, productTypeDescPower,
        productTypeDescTesting, productTypeDescAnalytics, subProductType,
        hwModelDescUser, hwModelDescAudio, hwModelDescPower,
        hwModelDescTesting, hwModelDescAnalytics, hwModelDescCamera,
        marketingName, marketingSocName, deviceName, deviceSubBrand, itunesFamilyID,
    ]

    static let regionGroup: [MGKey] = [
        regionCode, regionInfo, regionInfoSysconfig, countryOfOrigin, greenTea, notGreenTea,
    ]

    static let capabilityGroup: [MGKey] = [
        siriMode, supportsGenerativeModels, onDeviceSiriCapability, siriOfflineCapability,
        supportsSiriSpeaks, supportsSiriSpokenMessages, supportsSiriHub,
        supportsAlwaysListening, supportsAlwaysListeningHeySiri, supportsRaiseToSpeak,
        audioIntelligence, personalTranslator, photosCleanUp, handwritingSynthesis,
        supportsDynamicIsland, supportsAlwaysOnDisplay, supportsAODVibrancy, supportsAlwaysOnTime,
        supportsTapToWake, supports80ChargeLimit, supportsLandscapeFaceID,
        supportsThunderbolt, supportsLowLatency, supportsTwilight,
        supportsEnhancedMultitask, supportsCollisionSOS,
        supportsAODHighLuminance, supportsAODFlipbook, aodFlipbookCount, parallaxCapability,
        supportsHDRPhotoDisplay, supportsPWM, supportsDisplayPort, supportsLiquidGlass,
        supportsBootChime, supportsCameraControl, supportsCameraControlSettings,
        supportsActionButton, supportsAudioMix, supportsSpatialFaceTimeAudio, supportsPencil,
        ipadAppCompatibility, internalFeatures, internalSettingsBundle,
    ]

    static let protectedKeys: Set<String> = [
        uniqueDeviceID.hash, serialNumber.hash, imei.hash, uniqueChipID.hash,
        attestationUDID.hash, screenSerial.hash, batterySerial.hash,
    ]

    static let all: [MGKey] = identityGroup + descriptionGroup + regionGroup + capabilityGroup
}
