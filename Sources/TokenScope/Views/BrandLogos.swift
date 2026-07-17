import SwiftUI

// Official brand marks, generated from first-party SVG assets — do not hand-edit
// the Shape structs; regenerate with scripts (svg_to_swift.py) if the brands
// update their marks.
//
// Sources (fetched 2026-07-15 / Grok 2026-07-16):
// - Claude starburst: https://claude.ai/favicon.svg (viewBox 0 0 248 248)
// - OpenAI blossom:   https://openai.com favicon/inline logo (viewBox 0 0 41 41)
// - opencode "o":     github.com/sst/opencode packages/ui favicon-v3.svg (512)
// - Grok mark:        https://grok.com/images/favicon.svg (viewBox 0 0 512 512)
//                     local copy: assets/brand/grok-favicon.svg
//
// Official colors:
// - Claude coral "Crail" #D97757 (favicon fill, app-icon field, anthropic.com CTA)
// - Codex icon gradient #BFAFF9 → #7791F7 → #3128F5 on #232222 tile
//   (pixel-sampled from icon-codex-dark-color.png inside ChatGPT.app)
// - opencode: white mark + #5A5858 counter shade on #131010; dark-theme
//   identity off-white #F1ECEC, light-theme #211E1E (mark is monochrome)
// - Grok: tile #050505, mark #FCFCFC (from grok.com favicon.svg)

enum Brand {
    static let claudeCoral = Color(light: .rgb(0xD97757), dark: .rgb(0xD97757))
    static let claudeMarkIvory = Color(nsColor: .rgb(0xFEFCFB))
    static let codexTile = Color(nsColor: .rgb(0x232222))
    static let codexGradient = LinearGradient(
        colors: [
            Color(nsColor: .rgb(0xBFAFF9)),
            Color(nsColor: .rgb(0x7791F7)),
            Color(nsColor: .rgb(0x3128F5)),
        ],
        startPoint: .top, endPoint: .bottom
    )
    static let opencodeTile = Color(nsColor: .rgb(0x131010))
    static let opencodeShade = Color(nsColor: .rgb(0x5A5858))
    static let grokTile = Color(nsColor: .rgb(0x050505))
    static let grokMark = Color(nsColor: .rgb(0xFCFCFC))
}

/// The bare official mark in a single tint (for chips, filter rows, legends).
struct BrandGlyph: View {
    let agent: AgentKind
    var tint: Color

    var body: some View {
        switch agent {
        case .claudeCode:
            ClaudeLogoShape().fill(tint)
        case .codex:
            OpenAILogoShape().fill(tint)
        case .openCode:
            OpenCodeMarkShape().fill(tint, style: FillStyle(eoFill: true))
        case .grok:
            GrokMarkShape().fill(tint)
        }
    }
}

// MARK: - Generated shapes

/// Generated from official SVG (viewBox 0 0 248 248).
struct ClaudeLogoShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let x0 = rect.minX, y0 = rect.minY
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: x0 + x * w, y: y0 + y * h)
        }
        p.move(to: pt(0.2114, 0.6567))
        p.addLine(to: pt(0.3983, 0.5519))
        p.addLine(to: pt(0.4014, 0.5428))
        p.addLine(to: pt(0.3983, 0.5376))
        p.addLine(to: pt(0.3891, 0.5376))
        p.addLine(to: pt(0.3578, 0.5357))
        p.addLine(to: pt(0.2509, 0.5329))
        p.addLine(to: pt(0.1585, 0.5291))
        p.addLine(to: pt(0.0686, 0.5243))
        p.addLine(to: pt(0.0461, 0.5195))
        p.addLine(to: pt(0.0250, 0.4914))
        p.addLine(to: pt(0.0271, 0.4776))
        p.addLine(to: pt(0.0461, 0.4647))
        p.addLine(to: pt(0.0733, 0.4671))
        p.addLine(to: pt(0.1334, 0.4714))
        p.addLine(to: pt(0.2237, 0.4776))
        p.addLine(to: pt(0.2889, 0.4814))
        p.addLine(to: pt(0.3860, 0.4914))
        p.addLine(to: pt(0.4014, 0.4914))
        p.addLine(to: pt(0.4035, 0.4852))
        p.addLine(to: pt(0.3983, 0.4814))
        p.addLine(to: pt(0.3942, 0.4776))
        p.addLine(to: pt(0.3008, 0.4142))
        p.addLine(to: pt(0.1996, 0.3475))
        p.addLine(to: pt(0.1467, 0.3090))
        p.addLine(to: pt(0.1185, 0.2894))
        p.addLine(to: pt(0.1041, 0.2713))
        p.addLine(to: pt(0.0979, 0.2313))
        p.addLine(to: pt(0.1236, 0.2027))
        p.addLine(to: pt(0.1585, 0.2051))
        p.addLine(to: pt(0.1672, 0.2075))
        p.addLine(to: pt(0.2027, 0.2346))
        p.addLine(to: pt(0.2782, 0.2932))
        p.addLine(to: pt(0.3768, 0.3656))
        p.addLine(to: pt(0.3911, 0.3776))
        p.addLine(to: pt(0.3969, 0.3736))
        p.addLine(to: pt(0.3978, 0.3709))
        p.addLine(to: pt(0.3911, 0.3599))
        p.addLine(to: pt(0.3377, 0.2632))
        p.addLine(to: pt(0.2807, 0.1646))
        p.addLine(to: pt(0.2551, 0.1236))
        p.addLine(to: pt(0.2484, 0.0993))
        p.addCurve(to: pt(0.2443, 0.0703), control1: pt(0.2458, 0.0891), control2: pt(0.2443, 0.0807))
        p.addLine(to: pt(0.2735, 0.0302))
        p.addLine(to: pt(0.2900, 0.0250))
        p.addLine(to: pt(0.3295, 0.0302))
        p.addLine(to: pt(0.3459, 0.0445))
        p.addLine(to: pt(0.3706, 0.1008))
        p.addLine(to: pt(0.4101, 0.1889))
        p.addLine(to: pt(0.4718, 0.3090))
        p.addLine(to: pt(0.4897, 0.3447))
        p.addLine(to: pt(0.4995, 0.3776))
        p.addLine(to: pt(0.5031, 0.3876))
        p.addLine(to: pt(0.5092, 0.3876))
        p.addLine(to: pt(0.5092, 0.3818))
        p.addLine(to: pt(0.5144, 0.3142))
        p.addLine(to: pt(0.5236, 0.2313))
        p.addLine(to: pt(0.5329, 0.1246))
        p.addLine(to: pt(0.5359, 0.0946))
        p.addLine(to: pt(0.5508, 0.0583))
        p.addLine(to: pt(0.5806, 0.0388))
        p.addLine(to: pt(0.6037, 0.0498))
        p.addLine(to: pt(0.6227, 0.0769))
        p.addLine(to: pt(0.6202, 0.0946))
        p.addLine(to: pt(0.6089, 0.1679))
        p.addLine(to: pt(0.5868, 0.2827))
        p.addLine(to: pt(0.5724, 0.3599))
        p.addLine(to: pt(0.5806, 0.3599))
        p.addLine(to: pt(0.5904, 0.3499))
        p.addLine(to: pt(0.6294, 0.2985))
        p.addLine(to: pt(0.6946, 0.2165))
        p.addLine(to: pt(0.7234, 0.1841))
        p.addLine(to: pt(0.7573, 0.1484))
        p.addLine(to: pt(0.7788, 0.1312))
        p.addLine(to: pt(0.8199, 0.1312))
        p.addLine(to: pt(0.8497, 0.1760))
        p.addLine(to: pt(0.8364, 0.2222))
        p.addLine(to: pt(0.7942, 0.2756))
        p.addLine(to: pt(0.7593, 0.3209))
        p.addLine(to: pt(0.7093, 0.3879))
        p.addLine(to: pt(0.6782, 0.4419))
        p.addLine(to: pt(0.6810, 0.4463))
        p.addLine(to: pt(0.6885, 0.4457))
        p.addLine(to: pt(0.8014, 0.4214))
        p.addLine(to: pt(0.8625, 0.4104))
        p.addLine(to: pt(0.9355, 0.3980))
        p.addLine(to: pt(0.9683, 0.4133))
        p.addLine(to: pt(0.9719, 0.4290))
        p.addLine(to: pt(0.9591, 0.4609))
        p.addLine(to: pt(0.8810, 0.4800))
        p.addLine(to: pt(0.7896, 0.4986))
        p.addLine(to: pt(0.6535, 0.5306))
        p.addLine(to: pt(0.6520, 0.5318))
        p.addLine(to: pt(0.6538, 0.5345))
        p.addLine(to: pt(0.7152, 0.5400))
        p.addLine(to: pt(0.7414, 0.5414))
        p.addLine(to: pt(0.8055, 0.5414))
        p.addLine(to: pt(0.9252, 0.5505))
        p.addLine(to: pt(0.9565, 0.5710))
        p.addLine(to: pt(0.9750, 0.5962))
        p.addLine(to: pt(0.9719, 0.6158))
        p.addLine(to: pt(0.9236, 0.6401))
        p.addLine(to: pt(0.8589, 0.6248))
        p.addLine(to: pt(0.7075, 0.5886))
        p.addLine(to: pt(0.6556, 0.5758))
        p.addLine(to: pt(0.6484, 0.5758))
        p.addLine(to: pt(0.6484, 0.5800))
        p.addLine(to: pt(0.6915, 0.6224))
        p.addLine(to: pt(0.7711, 0.6939))
        p.addLine(to: pt(0.8702, 0.7863))
        p.addLine(to: pt(0.8754, 0.8092))
        p.addLine(to: pt(0.8625, 0.8273))
        p.addLine(to: pt(0.8492, 0.8254))
        p.addLine(to: pt(0.7619, 0.7597))
        p.addLine(to: pt(0.7280, 0.7301))
        p.addLine(to: pt(0.6520, 0.6658))
        p.addLine(to: pt(0.6469, 0.6658))
        p.addLine(to: pt(0.6469, 0.6725))
        p.addLine(to: pt(0.6643, 0.6982))
        p.addLine(to: pt(0.7573, 0.8378))
        p.addLine(to: pt(0.7619, 0.8807))
        p.addLine(to: pt(0.7552, 0.8945))
        p.addLine(to: pt(0.7311, 0.9031))
        p.addLine(to: pt(0.7049, 0.8983))
        p.addLine(to: pt(0.6499, 0.8216))
        p.addLine(to: pt(0.5940, 0.7358))
        p.addLine(to: pt(0.5488, 0.6586))
        p.addLine(to: pt(0.5433, 0.6621))
        p.addLine(to: pt(0.5164, 0.9493))
        p.addLine(to: pt(0.5041, 0.9640))
        p.addLine(to: pt(0.4754, 0.9750))
        p.addLine(to: pt(0.4512, 0.9569))
        p.addLine(to: pt(0.4384, 0.9274))
        p.addLine(to: pt(0.4512, 0.8688))
        p.addLine(to: pt(0.4666, 0.7925))
        p.addLine(to: pt(0.4789, 0.7320))
        p.addLine(to: pt(0.4902, 0.6567))
        p.addLine(to: pt(0.4971, 0.6316))
        p.addLine(to: pt(0.4965, 0.6299))
        p.addLine(to: pt(0.4910, 0.6308))
        p.addLine(to: pt(0.4343, 0.7087))
        p.addLine(to: pt(0.3480, 0.8254))
        p.addLine(to: pt(0.2797, 0.8983))
        p.addLine(to: pt(0.2633, 0.9050))
        p.addLine(to: pt(0.2350, 0.8902))
        p.addLine(to: pt(0.2376, 0.8640))
        p.addLine(to: pt(0.2535, 0.8406))
        p.addLine(to: pt(0.3480, 0.7206))
        p.addLine(to: pt(0.4050, 0.6458))
        p.addLine(to: pt(0.4417, 0.6029))
        p.addLine(to: pt(0.4414, 0.5966))
        p.addLine(to: pt(0.4394, 0.5965))
        p.addLine(to: pt(0.1883, 0.7601))
        p.addLine(to: pt(0.1436, 0.7658))
        p.addLine(to: pt(0.1241, 0.7477))
        p.addLine(to: pt(0.1267, 0.7182))
        p.addLine(to: pt(0.1359, 0.7087))
        p.addLine(to: pt(0.2114, 0.6567))
        p.closeSubpath()
        return p
    }
}

/// Generated from official SVG (viewBox 0 0 41 41).
struct OpenAILogoShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let x0 = rect.minX, y0 = rect.minY
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: x0 + x * w, y: y0 + y * h)
        }
        p.move(to: pt(0.9154, 0.4115))
        p.addCurve(to: pt(0.9266, 0.3094), control1: pt(0.9264, 0.3786), control2: pt(0.9302, 0.3438))
        p.addCurve(to: pt(0.8945, 0.2119), control1: pt(0.9229, 0.2750), control2: pt(0.9120, 0.2417))
        p.addCurve(to: pt(0.7814, 0.1097), control1: pt(0.8686, 0.1667), control2: pt(0.8290, 0.1309))
        p.addCurve(to: pt(0.6298, 0.0939), control1: pt(0.7338, 0.0885), control2: pt(0.6807, 0.0830))
        p.addCurve(to: pt(0.5470, 0.0333), control1: pt(0.6068, 0.0680), control2: pt(0.5786, 0.0473))
        p.addCurve(to: pt(0.4465, 0.0122), control1: pt(0.5154, 0.0192), control2: pt(0.4811, 0.0120))
        p.addCurve(to: pt(0.3015, 0.0591), control1: pt(0.3944, 0.0121), control2: pt(0.3436, 0.0285))
        p.addCurve(to: pt(0.2120, 0.1824), control1: pt(0.2594, 0.0897), control2: pt(0.2280, 0.1328))
        p.addCurve(to: pt(0.1180, 0.2238), control1: pt(0.1781, 0.1893), control2: pt(0.1460, 0.2034))
        p.addCurve(to: pt(0.0495, 0.3003), control1: pt(0.0900, 0.2441), control2: pt(0.0666, 0.2702))
        p.addCurve(to: pt(0.0176, 0.4493), control1: pt(0.0233, 0.3453), control2: pt(0.0122, 0.3975))
        p.addCurve(to: pt(0.0797, 0.5885), control1: pt(0.0230, 0.5011), control2: pt(0.0448, 0.5499))
        p.addCurve(to: pt(0.0686, 0.6906), control1: pt(0.0688, 0.6214), control2: pt(0.0650, 0.6562))
        p.addCurve(to: pt(0.1006, 0.7881), control1: pt(0.0722, 0.7250), control2: pt(0.0831, 0.7583))
        p.addCurve(to: pt(0.2137, 0.8903), control1: pt(0.1265, 0.8333), control2: pt(0.1662, 0.8691))
        p.addCurve(to: pt(0.3653, 0.9061), control1: pt(0.2613, 0.9115), control2: pt(0.3144, 0.9170))
        p.addCurve(to: pt(0.4482, 0.9667), control1: pt(0.3883, 0.9320), control2: pt(0.4166, 0.9527))
        p.addCurve(to: pt(0.5486, 0.9878), control1: pt(0.4798, 0.9808), control2: pt(0.5140, 0.9880))
        p.addCurve(to: pt(0.6937, 0.9409), control1: pt(0.6007, 0.9879), control2: pt(0.6515, 0.9715))
        p.addCurve(to: pt(0.7832, 0.8175), control1: pt(0.7359, 0.9103), control2: pt(0.7672, 0.8671))
        p.addCurve(to: pt(0.8772, 0.7761), control1: pt(0.8171, 0.8106), control2: pt(0.8492, 0.7965))
        p.addCurve(to: pt(0.9457, 0.6996), control1: pt(0.9052, 0.7558), control2: pt(0.9286, 0.7297))
        p.addCurve(to: pt(0.9775, 0.5506), control1: pt(0.9718, 0.6546), control2: pt(0.9830, 0.6024))
        p.addCurve(to: pt(0.9154, 0.4115), control1: pt(0.9721, 0.4988), control2: pt(0.9503, 0.4501))
        p.closeSubpath()
        p.move(to: pt(0.5487, 0.9240))
        p.addCurve(to: pt(0.4317, 0.8817), control1: pt(0.5060, 0.9241), control2: pt(0.4645, 0.9091))
        p.addCurve(to: pt(0.4375, 0.8784), control1: pt(0.4332, 0.8809), control2: pt(0.4358, 0.8795))
        p.addLine(to: pt(0.6317, 0.7662))
        p.addCurve(to: pt(0.6434, 0.7546), control1: pt(0.6366, 0.7635), control2: pt(0.6406, 0.7594))
        p.addCurve(to: pt(0.6477, 0.7386), control1: pt(0.6463, 0.7497), control2: pt(0.6477, 0.7442))
        p.addLine(to: pt(0.6477, 0.4647))
        p.addLine(to: pt(0.7298, 0.5121))
        p.addCurve(to: pt(0.7309, 0.5131), control1: pt(0.7302, 0.5124), control2: pt(0.7306, 0.5127))
        p.addCurve(to: pt(0.7314, 0.5144), control1: pt(0.7311, 0.5135), control2: pt(0.7313, 0.5139))
        p.addLine(to: pt(0.7314, 0.7412))
        p.addCurve(to: pt(0.6778, 0.8703), control1: pt(0.7313, 0.7896), control2: pt(0.7121, 0.8361))
        p.addCurve(to: pt(0.5487, 0.9240), control1: pt(0.6436, 0.9046), control2: pt(0.5972, 0.9239))
        p.closeSubpath()
        p.move(to: pt(0.1559, 0.7563))
        p.addCurve(to: pt(0.1341, 0.6337), control1: pt(0.1345, 0.7192), control2: pt(0.1268, 0.6759))
        p.addCurve(to: pt(0.1399, 0.6372), control1: pt(0.1355, 0.6346), control2: pt(0.1381, 0.6361))
        p.addLine(to: pt(0.3341, 0.7494))
        p.addCurve(to: pt(0.3501, 0.7537), control1: pt(0.3390, 0.7522), control2: pt(0.3445, 0.7537))
        p.addCurve(to: pt(0.3660, 0.7494), control1: pt(0.3557, 0.7537), control2: pt(0.3612, 0.7522))
        p.addLine(to: pt(0.6032, 0.6124))
        p.addLine(to: pt(0.6032, 0.7073))
        p.addCurve(to: pt(0.6029, 0.7087), control1: pt(0.6032, 0.7077), control2: pt(0.6031, 0.7082))
        p.addCurve(to: pt(0.6020, 0.7098), control1: pt(0.6027, 0.7091), control2: pt(0.6024, 0.7095))
        p.addLine(to: pt(0.4057, 0.8232))
        p.addCurve(to: pt(0.2669, 0.8414), control1: pt(0.3636, 0.8474), control2: pt(0.3138, 0.8539))
        p.addCurve(to: pt(0.1559, 0.7563), control1: pt(0.2201, 0.8288), control2: pt(0.1802, 0.7982))
        p.closeSubpath()
        p.move(to: pt(0.1048, 0.3322))
        p.addCurve(to: pt(0.2000, 0.2520), control1: pt(0.1261, 0.2951), control2: pt(0.1598, 0.2667))
        p.addCurve(to: pt(0.1999, 0.2587), control1: pt(0.2000, 0.2537), control2: pt(0.1999, 0.2567))
        p.addLine(to: pt(0.1999, 0.4831))
        p.addCurve(to: pt(0.2041, 0.4991), control1: pt(0.1998, 0.4887), control2: pt(0.2013, 0.4942))
        p.addCurve(to: pt(0.2158, 0.5107), control1: pt(0.2069, 0.5039), control2: pt(0.2109, 0.5080))
        p.addLine(to: pt(0.4530, 0.6477))
        p.addLine(to: pt(0.3709, 0.6951))
        p.addCurve(to: pt(0.3695, 0.6955), control1: pt(0.3705, 0.6953), control2: pt(0.3700, 0.6955))
        p.addCurve(to: pt(0.3681, 0.6953), control1: pt(0.3690, 0.6956), control2: pt(0.3686, 0.6955))
        p.addLine(to: pt(0.1717, 0.5818))
        p.addCurve(to: pt(0.0867, 0.4708), control1: pt(0.1298, 0.5576), control2: pt(0.0992, 0.5176))
        p.addCurve(to: pt(0.1048, 0.3322), control1: pt(0.0741, 0.4240), control2: pt(0.0806, 0.3742))
        p.closeSubpath()
        p.move(to: pt(0.7794, 0.4892))
        p.addLine(to: pt(0.5422, 0.3522))
        p.addLine(to: pt(0.6243, 0.3048))
        p.addCurve(to: pt(0.6257, 0.3044), control1: pt(0.6247, 0.3046), control2: pt(0.6252, 0.3044))
        p.addCurve(to: pt(0.6271, 0.3046), control1: pt(0.6262, 0.3043), control2: pt(0.6267, 0.3044))
        p.addLine(to: pt(0.8235, 0.4180))
        p.addCurve(to: pt(0.8942, 0.4917), control1: pt(0.8536, 0.4353), control2: pt(0.8781, 0.4609))
        p.addCurve(to: pt(0.9142, 0.5919), control1: pt(0.9102, 0.5225), control2: pt(0.9172, 0.5573))
        p.addCurve(to: pt(0.8774, 0.6872), control1: pt(0.9113, 0.6265), control2: pt(0.8985, 0.6596))
        p.addCurve(to: pt(0.7952, 0.7479), control1: pt(0.8563, 0.7148), control2: pt(0.8278, 0.7359))
        p.addCurve(to: pt(0.7952, 0.7412), control1: pt(0.7952, 0.7462), control2: pt(0.7952, 0.7433))
        p.addLine(to: pt(0.7952, 0.5168))
        p.addCurve(to: pt(0.7911, 0.5008), control1: pt(0.7953, 0.5112), control2: pt(0.7938, 0.5057))
        p.addCurve(to: pt(0.7794, 0.4892), control1: pt(0.7883, 0.4960), control2: pt(0.7842, 0.4919))
        p.closeSubpath()
        p.move(to: pt(0.8611, 0.3662))
        p.addCurve(to: pt(0.8553, 0.3627), control1: pt(0.8597, 0.3653), control2: pt(0.8571, 0.3638))
        p.addLine(to: pt(0.6611, 0.2505))
        p.addCurve(to: pt(0.6451, 0.2462), control1: pt(0.6562, 0.2477), control2: pt(0.6507, 0.2462))
        p.addCurve(to: pt(0.6292, 0.2505), control1: pt(0.6395, 0.2462), control2: pt(0.6340, 0.2477))
        p.addLine(to: pt(0.3920, 0.3875))
        p.addLine(to: pt(0.3920, 0.2926))
        p.addCurve(to: pt(0.3923, 0.2912), control1: pt(0.3920, 0.2922), control2: pt(0.3921, 0.2917))
        p.addCurve(to: pt(0.3932, 0.2901), control1: pt(0.3925, 0.2908), control2: pt(0.3928, 0.2904))
        p.addLine(to: pt(0.5896, 0.1768))
        p.addCurve(to: pt(0.6887, 0.1526), control1: pt(0.6196, 0.1595), control2: pt(0.6540, 0.1511))
        p.addCurve(to: pt(0.7855, 0.1852), control1: pt(0.7234, 0.1540), control2: pt(0.7570, 0.1654))
        p.addCurve(to: pt(0.8496, 0.2647), control1: pt(0.8140, 0.2051), control2: pt(0.8362, 0.2327))
        p.addCurve(to: pt(0.8611, 0.3662), control1: pt(0.8630, 0.2967), control2: pt(0.8670, 0.3319))
        p.closeSubpath()
        p.move(to: pt(0.3474, 0.5352))
        p.addLine(to: pt(0.2652, 0.4878))
        p.addCurve(to: pt(0.2642, 0.4868), control1: pt(0.2648, 0.4875), control2: pt(0.2644, 0.4872))
        p.addCurve(to: pt(0.2637, 0.4855), control1: pt(0.2639, 0.4864), control2: pt(0.2637, 0.4860))
        p.addLine(to: pt(0.2637, 0.2587))
        p.addCurve(to: pt(0.2922, 0.1607), control1: pt(0.2637, 0.2240), control2: pt(0.2736, 0.1900))
        p.addCurve(to: pt(0.3690, 0.0932), control1: pt(0.3109, 0.1314), control2: pt(0.3375, 0.1080))
        p.addCurve(to: pt(0.4699, 0.0775), control1: pt(0.4004, 0.0785), control2: pt(0.4354, 0.0730))
        p.addCurve(to: pt(0.5635, 0.1183), control1: pt(0.5043, 0.0819), control2: pt(0.5368, 0.0961))
        p.addCurve(to: pt(0.5577, 0.1216), control1: pt(0.5620, 0.1191), control2: pt(0.5594, 0.1205))
        p.addLine(to: pt(0.3635, 0.2338))
        p.addCurve(to: pt(0.3517, 0.2454), control1: pt(0.3586, 0.2366), control2: pt(0.3546, 0.2406))
        p.addCurve(to: pt(0.3475, 0.2614), control1: pt(0.3489, 0.2503), control2: pt(0.3475, 0.2558))
        p.addLine(to: pt(0.3474, 0.5352))
        p.closeSubpath()
        p.move(to: pt(0.3920, 0.4390))
        p.addLine(to: pt(0.4976, 0.3780))
        p.addLine(to: pt(0.6032, 0.4390))
        p.addLine(to: pt(0.6032, 0.5609))
        p.addLine(to: pt(0.4976, 0.6219))
        p.addLine(to: pt(0.3920, 0.5609))
        p.addLine(to: pt(0.3920, 0.4390))
        p.closeSubpath()
        return p
    }
}

/// Generated from official SVG (viewBox 0 0 512 512).
struct OpenCodeShadeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let x0 = rect.minX, y0 = rect.minY
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: x0 + x * w, y: y0 + y * h)
        }
        p.move(to: pt(0.6250, 0.4375))
        p.addLine(to: pt(0.6250, 0.6875))
        p.addLine(to: pt(0.3750, 0.6875))
        p.addLine(to: pt(0.3750, 0.4375))
        p.addLine(to: pt(0.6250, 0.4375))
        p.closeSubpath()
        return p
    }
}

/// Generated from official SVG (viewBox 0 0 512 512).
struct OpenCodeMarkShape: Shape {
    static let usesEvenOddFill = true
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let x0 = rect.minX, y0 = rect.minY
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: x0 + x * w, y: y0 + y * h)
        }
        p.move(to: pt(0.7500, 0.8125))
        p.addLine(to: pt(0.2500, 0.8125))
        p.addLine(to: pt(0.2500, 0.1875))
        p.addLine(to: pt(0.7500, 0.1875))
        p.addLine(to: pt(0.7500, 0.8125))
        p.closeSubpath()
        p.move(to: pt(0.6250, 0.3125))
        p.addLine(to: pt(0.3750, 0.3125))
        p.addLine(to: pt(0.3750, 0.6875))
        p.addLine(to: pt(0.6250, 0.6875))
        p.addLine(to: pt(0.6250, 0.3125))
        p.closeSubpath()
        return p
    }
}

/// Official Grok mark from https://grok.com/images/favicon.svg (viewBox 0 0 512 512).
/// Two filled subpaths (#FCFCFC on #050505 tile in the source icon).
struct GrokMarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let x0 = rect.minX, y0 = rect.minY
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: x0 + x * w, y: y0 + y * h)
        }
        // Subpath 1
        p.move(to: pt(0.411102, 0.610857))
        p.addLine(to: pt(0.670830, 0.410904))
        p.addCurve(to: pt(0.707828, 0.420150), control1: pt(0.683562, 0.401102), control2: pt(0.701762, 0.404926))
        p.addCurve(to: pt(0.661963, 0.663209), control1: pt(0.739762, 0.500451), control2: pt(0.725496, 0.596953))
        p.addCurve(to: pt(0.429234, 0.710904), control1: pt(0.598432, 0.729467), control2: pt(0.510033, 0.743998))
        p.addLine(to: pt(0.340971, 0.753521))
        p.addCurve(to: pt(0.717361, 0.721193), control1: pt(0.467566, 0.843766), control2: pt(0.621297, 0.821447))
        p.addCurve(to: pt(0.795094, 0.435725), control1: pt(0.793561, 0.641727), control2: pt(0.817160, 0.533406))
        p.addLine(to: pt(0.795293, 0.435934))
        p.addCurve(to: pt(0.884824, 0.117788), control1: pt(0.763295, 0.292434), control2: pt(0.803160, 0.235076))
        p.addCurve(to: pt(0.890625, 0.109375), control1: pt(0.886758, 0.115006), control2: pt(0.888691, 0.112226))
        p.addLine(to: pt(0.783160, 0.221449))
        p.addLine(to: pt(0.783160, 0.221102))
        p.addLine(to: pt(0.411035, 0.610926))
        p.closeSubpath()
        // Subpath 2
        p.move(to: pt(0.357504, 0.659455))
        p.addCurve(to: pt(0.359836, 0.348053), control1: pt(0.266639, 0.568934), control2: pt(0.282305, 0.428842))
        p.addCurve(to: pt(0.593098, 0.299734), control1: pt(0.417168, 0.288262), control2: pt(0.511100, 0.263859))
        p.addLine(to: pt(0.681162, 0.257324))
        p.addCurve(to: pt(0.621631, 0.223465), control1: pt(0.665297, 0.245365), control2: pt(0.644963, 0.232504))
        p.addCurve(to: pt(0.304170, 0.290070), control1: pt(0.516166, 0.178204), control2: pt(0.389902, 0.200730))
        p.addCurve(to: pt(0.240305, 0.621146), control1: pt(0.221705, 0.376072), control2: pt(0.195773, 0.508309))
        p.addCurve(to: pt(0.164107, 0.825342), control1: pt(0.273572, 0.705480), control2: pt(0.219039, 0.765133))
        p.addCurve(to: pt(0.109375, 0.890625), control1: pt(0.144641, 0.846686), control2: pt(0.125108, 0.868029))
        p.addLine(to: pt(0.357436, 0.659525))
        p.closeSubpath()
        return p
    }
}
