import SwiftUI

enum WorkStatus: String, Codable, CaseIterable {
    case working = "شغال"
    case waiting = "ينتظر موافقة"
    case idle = "استراحة"
    case stopped = "واقف"
    var color: Color {
        switch self {
        case .working: return .green
        case .waiting: return .orange
        case .idle: return .blue
        case .stopped: return .gray
        }
    }
    var icon: String {
        switch self {
        case .working: return "bolt.fill"
        case .waiting: return "hourglass"
        case .idle: return "cup.and.saucer.fill"
        case .stopped: return "pause.circle.fill"
        }
    }
}

struct Department: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let icon: String
    let color: Color
    var status: WorkStatus
    var summary: String
    var nextStep: String
    // normalized room rect in office scene
    let roomX: Double; let roomY: Double; let roomW: Double; let roomH: Double
}

struct Employee: Identifiable, Hashable {
    let id: String
    let name: String
    let role: String
    let departmentID: String
    var status: WorkStatus
    var task: String
    var nextStep: String
    var liveProgress: Double? = nil
    let deskX: Double; let deskY: Double
    var initials: String { String(name.prefix(1)) }
}

struct TaskItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var department: String
    var done: Bool = false
    var needsApproval: Bool = false
    var pendingSync: Bool? = nil
}

struct IdeaItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var detail: String
    var department: String
    var employeeID: String
    var score: Int
    var state: String = "pending" // pending / approved / rejected
    var pendingSync: Bool? = nil
}

struct EmployeeOverride: Codable {
    var task: String
    var statusRaw: String
}

enum CompanyData {
    static let departments: [Department] = [
        .init(id:"manager", name:"مكتب مصعب", subtitle:"الإدارة والموافقات", icon:"person.crop.circle.badge.checkmark", color:.yellow, status:.working, summary:"القرارات والموافقات النهائية عند مصعب.", nextStep:"مراجعة لوحة الموافقات.", roomX:0.36, roomY:0.03, roomW:0.28, roomH:0.20),
        .init(id:"apps", name:"التطبيقات", subtitle:"iOS + IPA", icon:"iphone", color:.blue, status:.working, summary:"مدير فرع جازان بُني عبر Codemagic ووُقّع وثُبّت وشغال، ومصعب يجرّبه ويجهّز تعديلاته. تطبيق الشركة مثبت والمزامنة المباشرة شغالة، وإعادة تصميم المكتب مدفوعة وتنتظر إعادة البناء والاعتماد.", nextStep:"استلام تعديلات مصعب على جازان وإعادة بناء تطبيق الشركة لاعتماد التصميم.", roomX:0.67, roomY:0.37, roomW:0.30, roomH:0.27),
        .init(id:"nocturne", name:"Nocturne Drift", subtitle:"قناة النوم + @baanyfonein", icon:"moon.stars.fill", color:.indigo, status:.working, summary:"شورت يومي وفيديو طويل كل يومين إلى ثلاثة، بموافقة مصعب قبل النشر.", nextStep:"فيديو اليوم ومتابعة الميزات المتقدمة.", roomX:0.67, roomY:0.03, roomW:0.30, roomH:0.30),
        .init(id:"strange", name:"The Strange Past", subtitle:"يوتيوب + تيك توك @bany_015", icon:"play.rectangle.fill", color:.red, status:.stopped, summary:"النشر واقف بأمر مصعب منذ 24 ديسمبر. حلقة Roanoke جاهزة وغير منشورة، ودبلجة Bonnie & Clyde غير مؤهلة.", nextStep:"لا نشر حتى يقول مصعب استأنف.", roomX:0.03, roomY:0.03, roomW:0.30, roomH:0.30),
        .init(id:"canva", name:"Bany Studio", subtitle:"Canva + Gumroad", icon:"paintpalette.fill", color:.teal, status:.stopped, summary:"10 قوالب منشورة كمعرض، طلب Canva Creators قيد المراجعة. العمل واقف منذ 25 ديسمبر حتى يقول مصعب.", nextStep:"انتظار أمر الاستئناف.", roomX:0.03, roomY:0.37, roomW:0.30, roomH:0.27),
        .init(id:"kdp", name:"Amazon KDP", subtitle:"كتب التلوين", icon:"book.fill", color:.orange, status:.stopped, summary:"كتاب Capybara اكتمل ولم يُرفع. المشروع واقف بأمر مصعب.", nextStep:"لا عمل حتى الاستئناف.", roomX:0.36, roomY:0.27, roomW:0.28, roomH:0.27),
        .init(id:"coffee", name:"الكوفي والألعاب", subtitle:"استراحة الفريق", icon:"cup.and.saucer.fill", color:.pink, status:.idle, summary:"الموظفون الواقفون أو في استراحة يجتمعون هنا.", nextStep:"—", roomX:0.53, roomY:0.68, roomW:0.44, roomH:0.24),
    ]
    static func dept(_ id: String) -> Department { departments.first { $0.id == id } ?? departments[0] }

    static let employees: [Employee] = [
        .init(id:"e1", name:"ليان", role:"مديرة المحتوى", departmentID:"strange", status:.stopped, task:"حلقة Roanoke جاهزة وغير منشورة", nextStep:"انتظار أمر الاستئناف", deskX:0.12, deskY:0.16),
        .init(id:"e2", name:"عمر", role:"مونتير الحلقات", departmentID:"strange", status:.idle, task:"لا مونتاج جديد أثناء الوقف", nextStep:"استراحة في الكوفي", deskX:0.23, deskY:0.16),
        .init(id:"e3", name:"سارة", role:"مسؤولة الدبلجة", departmentID:"strange", status:.waiting, task:"دبلجة Bonnie & Clyde غير مؤهلة", nextStep:"إعادة فحص لاحقة", deskX:0.17, deskY:0.26),
        .init(id:"e4", name:"نور", role:"منتجة النوم", departmentID:"nocturne", status:.working, task:"فيديو نوم طويل جديد", nextStep:"عرضه على مصعب قبل النشر", deskX:0.76, deskY:0.16),
        .init(id:"e5", name:"خالد", role:"مصمم المشاهد", departmentID:"nocturne", status:.working, task:"مشهد ليلي والمطر نازل لتحت", nextStep:"فحص الجودة", deskX:0.88, deskY:0.16),
        .init(id:"e6", name:"ريم", role:"مسؤولة الشورتس", departmentID:"nocturne", status:.working, task:"شورت اليوم مع دعوة للفيديو الكامل", nextStep:"موافقة مصعب", deskX:0.82, deskY:0.26),
        .init(id:"e7", name:"هند", role:"مصممة القوالب", departmentID:"canva", status:.stopped, task:"10 قوالب عربية منشورة كمعرض", nextStep:"واقفة حتى أمر مصعب", deskX:0.12, deskY:0.48),
        .init(id:"e8", name:"فارس", role:"مسؤول المتجر", departmentID:"canva", status:.stopped, task:"حزمة Gumroad جاهزة بسعر 19 دولار", nextStep:"إنشاء الحساب عند الاستئناف", deskX:0.24, deskY:0.48),
        .init(id:"e9", name:"جود", role:"رسامة الكتب", departmentID:"kdp", status:.idle, task:"50 رسمة Capybara مكتملة", nextStep:"استراحة", deskX:0.44, deskY:0.39),
        .init(id:"e10", name:"زياد", role:"ناشر KDP", departmentID:"kdp", status:.stopped, task:"الكتاب لم يُرفع", nextStep:"انتظار الاستئناف", deskX:0.56, deskY:0.39),
        .init(id:"e11", name:"آدم", role:"مطور iOS", departmentID:"apps", status:.working, task:"تطبيق الشركة مثبت والمزامنة المباشرة شغالة", nextStep:"إعادة البناء لاعتماد تصميم المكتب الجديد", deskX:0.76, deskY:0.48),
        .init(id:"e12", name:"مريم", role:"مهندسة البناء", departmentID:"apps", status:.working, task:"مدير فرع جازان مثبت وشغال ومصعب يجرّبه", nextStep:"تنفيذ تعديلات مصعب بعد التجربة", deskX:0.88, deskY:0.48),
        .init(id:"e14", name:"دانة", role:"منسقة الاجتماعات", departmentID:"manager", status:.working, task:"تنظيم موافقات مصعب", nextStep:"لوحة المهام", deskX:0.44, deskY:0.13),
        .init(id:"e15", name:"سلطان", role:"محلل الأداء", departmentID:"manager", status:.working, task:"أرقام القنوات الصادقة", nextStep:"تقرير عند الطلب", deskX:0.56, deskY:0.13),
        .init(id:"e16", name:"تالا", role:"كاتبة السكربت", departmentID:"strange", status:.idle, task:"بنك حلقات تاريخية", nextStep:"استراحة ألعاب", deskX:0.08, deskY:0.26),
        .init(id:"e17", name:"بدر", role:"مهندس الصوت", departmentID:"nocturne", status:.idle, task:"موسيقى أصلية هادئة", nextStep:"كوفي", deskX:0.70, deskY:0.26),
        .init(id:"e18", name:"لينا", role:"هوية بصرية", departmentID:"canva", status:.idle, task:"هوية Bany Studio كحلي وذهبي", nextStep:"استراحة", deskX:0.18, deskY:0.57),
        .init(id:"e19", name:"حسام", role:"جودة الفيديو", departmentID:"manager", status:.working, task:"فحص كل مشهد قبل العرض", nextStep:"لا نشر بدون موافقة", deskX:0.50, deskY:0.20),
    ]

    static let seedIdeas: [IdeaItem] = [
        .init(title:"حلقة تاريخية جديدة بعد الاستئناف", detail:"موضوع فايرل من بنك الحلقات، لا إنتاج ولا نشر حتى يقول مصعب استأنف.", department:"The Strange Past", employeeID:"e1", score:88),
        .init(title:"فيديو نوم بمشهد مطر جديد", detail:"مشهد ليلي أصلي والمطر نازل لتحت، يعرض على مصعب قبل النشر.", department:"Nocturne Drift", employeeID:"e4", score:96),
        .init(title:"شورت نوم يومي إضافي", detail:"شورت 9:16 مع دعوة للفيديو الكامل ورابطه في الوصف.", department:"Nocturne Drift", employeeID:"e6", score:91),
        .init(title:"اعتماد تصميم مكتب الشركة الجديد", detail:"إعادة بناء التطبيق في Codemagic وتثبيته لاعتماد مخطط المكتب المرتب.", department:"التطبيقات", employeeID:"e11", score:94),
        .init(title:"حزمة قوالب عربية جديدة", detail:"واقفة حتى يقول مصعب نكمل شغل Canva.", department:"Bany Studio", employeeID:"e7", score:82),
    ]

    static let seedTasks: [TaskItem] = [
        .init(title:"اعتماد حلقة Roanoke عند استئناف النشر", department:"The Strange Past", needsApproval:true),
        .init(title:"تعديلات مدير فرع جازان بعد تجربة مصعب", department:"التطبيقات"),
        .init(title:"إعادة بناء تطبيق الشركة لاعتماد تصميم المكتب", department:"التطبيقات"),
        .init(title:"موافقة فيديو Nocturne Drift القادم", department:"Nocturne Drift", needsApproval:true),
    ]
}

@MainActor
final class CompanyStore: ObservableObject {
    @Published var tasks: [TaskItem] { didSet { save() } }
    @Published var ideas: [IdeaItem] { didSet { saveIdeas() } }
    @Published var overrides: [String: EmployeeOverride] { didSet { saveOverrides() } }
    @Published var animationsOn: Bool { didSet { UserDefaults.standard.set(animationsOn, forKey:"animationsOn") } }
    // Live-linked state (online): merged over built-in defaults from status.json
    @Published var departments: [Department] = CompanyData.departments
    @Published var employees: [Employee] = CompanyData.employees
    @Published var isLive: Bool = false
    @Published var isSyncing: Bool = false
    @Published var lastSync: Date? = nil
    @Published var syncNote: String = "جارٍ الاتصال بالمشاريع…"
    private let cacheKey = "companyLiveCache.v1"
    private let cacheDateKey = "companyLiveCacheDate.v1"
    private let key = "companyTasks.v1"
    private let ideasKey = "companyIdeas.v1"
    private let overridesKey = "companyOverrides.v1"
    init() {
        animationsOn = UserDefaults.standard.object(forKey:"animationsOn") as? Bool ?? true
        if let data = UserDefaults.standard.data(forKey:key),
           let decoded = try? JSONDecoder().decode([TaskItem].self, from:data) {
            tasks = decoded.filter { $0.department != "الإدارة والإجازة" }
        } else { tasks = CompanyData.seedTasks }
        if let data = UserDefaults.standard.data(forKey:ideasKey),
           let decoded = try? JSONDecoder().decode([IdeaItem].self, from:data) {
            ideas = decoded.filter { $0.department != "الإدارة والإجازة" }
        } else { ideas = CompanyData.seedIdeas }
        if let data = UserDefaults.standard.data(forKey:overridesKey),
           let decoded = try? JSONDecoder().decode([String: EmployeeOverride].self, from:data) {
            overrides = decoded
        } else { overrides = [:] }
        loadCache()
    }
    private func save() {
        if let data = try? JSONEncoder().encode(tasks) { UserDefaults.standard.set(data, forKey:key) }
    }
    private func saveIdeas() {
        if let data = try? JSONEncoder().encode(ideas) { UserDefaults.standard.set(data, forKey:ideasKey) }
    }
    private func saveOverrides() {
        if let data = try? JSONEncoder().encode(overrides) { UserDefaults.standard.set(data, forKey:overridesKey) }
    }
    func add(_ title: String, department: String, approval: Bool) {
        tasks.insert(.init(title:title, department:department, needsApproval:approval, pendingSync:true), at:0)
    }
    func toggle(_ task: TaskItem) {
        if let i = tasks.firstIndex(where:{ $0.id == task.id }) { tasks[i].done.toggle() }
    }
    func approveTask(_ task: TaskItem) {
        if let i = tasks.firstIndex(where:{ $0.id == task.id }) { tasks[i].needsApproval = false; tasks[i].pendingSync = true }
    }
    func delete(at offsets: IndexSet) { tasks.remove(atOffsets:offsets) }

    // Effective employee after Mosab approves/rejects an idea (persisted).
    func effective(_ emp: Employee) -> Employee {
        guard let o = overrides[emp.id] else { return emp }
        var copy = emp
        copy.task = o.task
        copy.status = WorkStatus(rawValue: o.statusRaw) ?? emp.status
        return copy
    }
    var effectiveEmployees: [Employee] { employees.map { effective($0) } }
    func dept(_ id: String) -> Department { departments.first { $0.id == id } ?? CompanyData.dept(id) }
    var pendingSyncCount: Int { tasks.filter { $0.pendingSync == true }.count + ideas.filter { $0.pendingSync == true }.count }

    func approveIdea(_ idea: IdeaItem) {
        guard let i = ideas.firstIndex(where:{ $0.id == idea.id }) else { return }
        ideas[i].state = "approved"; ideas[i].pendingSync = true
        overrides[idea.employeeID] = EmployeeOverride(task: idea.title, statusRaw: WorkStatus.working.rawValue)
        if !tasks.contains(where:{ $0.title == idea.title }) {
            tasks.insert(.init(title: idea.title, department: idea.department, pendingSync: true), at: 0)
        }
    }
    func rejectIdea(_ idea: IdeaItem) {
        guard let i = ideas.firstIndex(where:{ $0.id == idea.id }) else { return }
        ideas[i].state = "rejected"; ideas[i].pendingSync = true
        overrides[idea.employeeID] = EmployeeOverride(task: "يراجع فكرة بديلة بعد رفض: \(idea.title)", statusRaw: WorkStatus.idle.rawValue)
    }
    func resetIdea(_ idea: IdeaItem) {
        guard let i = ideas.firstIndex(where:{ $0.id == idea.id }) else { return }
        ideas[i].state = "pending"
        overrides.removeValue(forKey: idea.employeeID)
    }

    func activeTaskCount(departmentName: String) -> Int {
        tasks.filter { $0.department == departmentName && !$0.done }.count
    }

    // Live progress: advances while the employee is working, deterministic per employee.
    func liveProgress(_ emp: Employee, time: Double) -> Double {
        let n = Double(Int(emp.id.dropFirst()) ?? 1)
        if let remote = emp.liveProgress, emp.status == .working {
            let elapsed = lastSync.map { Date().timeIntervalSince($0) / 120 } ?? 0
            return min(99, remote + min(4, max(0, elapsed)))
        }
        switch emp.status {
        case .working:
            let cycle = (time / (75 + n * 4) + n * 0.37).truncatingRemainder(dividingBy: 1)
            return min(97, 12 + cycle * 85)
        case .waiting: return 78 + sin(time * 0.4 + n) * 2
        case .idle: return 45
        case .stopped: return 0
        }
    }
    func bubbleText(_ emp: Employee, time: Double, index: Int) -> String? {
        let slot = Int(time / 5) + index
        guard slot % 3 == 0 else { return nil }
        let phrases: [String]
        if let remote = emp.liveProgress, emp.status == .working {
            let elapsed = lastSync.map { Date().timeIntervalSince($0) / 120 } ?? 0
            return "أشتغل الحين ⚡ \(Int(min(99, remote + min(4, max(0, elapsed)))))٪"
        }
        switch emp.status {
        case .working: phrases = ["أشتغل الحين ⚡", "قربت أخلّص", "فحص الجودة ✓", "أراجع التفاصيل"]
        case .waiting: phrases = ["بانتظار موافقتك", "جاهز للاعتماد"]
        case .idle: phrases = ["استراحة قهوة ☕", "جولة ألعاب 🎮"]
        case .stopped: phrases = ["واقف بأمر مصعب", "بانتظار الاستئناف"]
        }
        let base = phrases[(slot / 3) % phrases.count]
        if emp.status == .working {
            return base + " \(Int(liveProgress(emp, time: time)))٪"
        }
        return base
    }
}

enum Theme {
    static let navy = Color(red: 0.043, green: 0.071, blue: 0.149) // #0B1226
    static let navySoft = Color(red: 0.075, green: 0.110, blue: 0.220)
    static let gold = Color(red: 0.85, green: 0.68, blue: 0.25)
    static let goldLight = Color(red: 0.96, green: 0.83, blue: 0.45)
    static var background: LinearGradient {
        LinearGradient(colors: [navy, navySoft, navy], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct GlassCard: ViewModifier {
    var radius: CGFloat = 24
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color.white.opacity(0.07))
                    .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .stroke(LinearGradient(colors: [Theme.gold.opacity(0.45), Color.white.opacity(0.10)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
                    .shadow(color: .black.opacity(0.35), radius: 14, y: 6)
            )
    }
}
extension View {
    func glassCard(radius: CGFloat = 24) -> some View { modifier(GlassCard(radius: radius)) }
    func premiumBackground() -> some View {
        background(Theme.background.ignoresSafeArea())
            .preferredColorScheme(.dark)
    }
}

struct ProgressRing: View {
    var progress: Double
    var color: Color = Theme.gold
    var size: CGFloat = 54
    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.14), lineWidth: 6)
            Circle().trim(from: 0, to: min(1, max(0, progress / 100)))
                .stroke(color, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int(progress))٪").font(.caption.bold()).foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

struct Chip: View {
    var text: String
    var icon: String? = nil
    var color: Color = Theme.gold
    var body: some View {
        HStack(spacing: 4) {
            if let icon { Image(systemName: icon).font(.caption2.bold()) }
            Text(text).font(.caption.bold())
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(color.opacity(0.14), in: Capsule())
        .overlay(Capsule().stroke(color.opacity(0.35), lineWidth: 0.7))
    }
}

struct EmployeeProfile {
    let expertise: String
    let ownership: String      // المشروع/الجزء الذي يديره فعلياً
    let responsibilities: [String]
    let works: [String]        // أعمال ومخرجات حقيقية
    let kpi: String
}

extension CompanyData {
    static func profile(_ emp: Employee) -> EmployeeProfile {
        profiles[emp.id] ?? EmployeeProfile(expertise: emp.role, ownership: dept(emp.departmentID).name,
                                            responsibilities: [emp.task], works: [], kpi: emp.status.rawValue)
    }
    static let profiles: [String: EmployeeProfile] = [
        "e1": .init(expertise:"إدارة محتوى تاريخي واختيار مواضيع فايرل", ownership:"يدير حلقات The Strange Past وبنك المواضيع",
            responsibilities:["اختيار الحلقة القادمة من البنك","اعتماد العنوان والهوك قبل الإنتاج","لا نشر أثناء الوقف"],
            works:["حلقة Roanoke جاهزة 8:07 وغير منشورة","بنك: Mary Celeste وVoynich وTunguska وEarhart"],
            kpi:"حلقة جاهزة تنتظر الاستئناف"),
        "e2": .init(expertise:"مونتاج وثائقيات Fern وخرائط متحركة", ownership:"يدير مونتاج الحلقات والشورتس",
            responsibilities:["مونتاج بلا سبتيتل محروق","تغيير بصري كل 2-3 ثواني","فحص كل مشهد قبل العرض"],
            works:["حلقات Cooper وSatoshi بالهوية الرسمية","شورتس الحلقات المرتبطة بالفيديو الكامل"],
            kpi:"واقف مع وقف النشر"),
        "e3": .init(expertise:"ترجمة ودبلجة يوتيوب متعددة اللغات", ownership:"تدير لغات الحلقات والدبلجة",
            responsibilities:["نشر مسارات ترجمة منفصلة","متابعة الدبلجة التلقائية لكل فيديو","الإبلاغ عن اللغات غير المؤهلة"],
            works:["Cooper وSatoshi وMH370: دبلجة 20 لغة منشورة","Bonnie & Clyde: الدبلجة غير مؤهلة، الترجمة منشورة"],
            kpi:"3 حلقات بدبلجة كاملة"),
        "e4": .init(expertise:"إنتاج فيديوهات نوم طويلة 1-3 ساعات", ownership:"تدير إنتاج Nocturne Drift",
            responsibilities:["فيديو طويل كل يومين إلى ثلاثة","مشاهد وموسيقى أصلية مختلفة كل مرة","العرض على مصعب قبل النشر"],
            works:["الفيديو الأول 3 ساعات منشور","الفيديو الثاني: أمواج محيط ليلية 3 ساعات"],
            kpi:"فيديوهان طويلان منشوران"),
        "e5": .init(expertise:"تصميم مشاهد ليلية وحركة مطر واقعية", ownership:"يدير المشاهد البصرية لقناة النوم",
            responsibilities:["المطر ينزل لتحت دائماً","أغلفة 9:16 مصممة للشورتس","فحص الغلاف في شبكة البروفايل"],
            works:["مشاهد الفيديوهين الطويلين","إصلاح اتجاه المطر والغلاف الأسود"],
            kpi:"مشهد جديد لكل فيديو"),
        "e6": .init(expertise:"شورتس تيك توك ويوتيوب قصيرة", ownership:"تدير شورتس Nocturne Drift اليومية",
            responsibilities:["شورت يومي يوتيوب وتيك توك","دعوة بنهاية الشورت للفيديو الكامل","رابط الفيديو في الوصف"],
            works:["شورت إطلاق القناة","شورت الفيديو الثاني"],
            kpi:"شورت كل يوم"),
        "e7": .init(expertise:"تصميم قوالب عربية RTL في Canva", ownership:"تدير قوالب Bany Studio",
            responsibilities:["قوالب عربية جاهزة للبيع","عناصر مجانية فقط","عينة أولاً لاعتماد مصعب"],
            works:["10 قوالب عربية منشورة كمعرض","هوية كحلي وذهبي"],
            kpi:"10 قوالب، العمل واقف بأمر مصعب"),
        "e8": .init(expertise:"بيع منتجات رقمية ومتاجر إلكترونية", ownership:"يدير متجر Bany Studio على Gumroad",
            responsibilities:["حزمة القوالب وسعرها","وصف صادق: ملفات جاهزة لا روابط قابلة للتعديل","متابعة طلب Canva Creators"],
            works:["حزمة 10 قوالب بسعر 19 دولار جاهزة","طلب Creators مقدم مع إفصاح AI"],
            kpi:"بانتظار إنشاء الحساب عند الاستئناف"),
        "e9": .init(expertise:"رسم كتب تلوين Bold & Easy للأطفال", ownership:"تدير رسوم كتب Amazon KDP",
            responsibilities:["رسوم بسيطة بخطوط عريضة","برتقالة مخفية وحقيقة في كل صفحة","عينة قبل إكمال الكتاب"],
            works:["50 رسمة Capybara مكتملة","كتاب 106 صفحات 8.5×8.5"],
            kpi:"الكتاب مكتمل وغير مرفوع"),
        "e10": .init(expertise:"نشر كتب Amazon KDP وحقوق النشر", ownership:"يدير نشر KDP والحساب",
            responsibilities:["إفصاح AI: نعم دائماً","لا تسويق كرسم يدوي","تأكيد مصعب قبل أي نشر"],
            works:["غلاف Capybara v2 معتمد","خطوات إكمال الحساب جاهزة"],
            kpi:"واقف بأمر مصعب"),
        "e11": .init(expertise:"تطوير تطبيقات iOS أصلية SwiftUI", ownership:"يدير تطبيقات مصعب للآيفون",
            responsibilities:["تطبيقات أصلية كل شيء داخلها","تصميم Apple وعربي RTL","IPA غير موقع يوقعه مصعب"],
            works:["تطبيق شركة مصعب مثبت والمزامنة المباشرة شغالة","إعادة تصميم المكتب مدفوعة وتنتظر إعادة البناء"],
            kpi:"التصميم الجديد بانتظار الاعتماد"),
        "e12": .init(expertise:"بناء IPA عبر GitHub Actions وCodemagic", ownership:"تدير خطوط بناء التطبيقات",
            responsibilities:["سباق أجهزة macOS للبناء","التبديل لخدمة بديلة عند الازدحام","تسليم رابط IPA فور ظهوره"],
            works:["مدير فرع جازان بُني عبر Codemagic ووُقّع وثُبّت وشغال","مصعب يجرّب التطبيق ويجهّز تعديلاته"],
            kpi:"جازان شغال، التعديلات بعد التجربة"),
        "e14": .init(expertise:"تنسيق موافقات وجدولة أعمال", ownership:"تدير لوحة موافقات مصعب",
            responsibilities:["لا نشر بدون اعتماد مصعب","تجميع القرارات المعلقة","تذكير واحد مجمع لا إزعاج متكرر"],
            works:["لوحة أفكار وموافقات داخل التطبيق","تنظيم أقسام الشركة"],
            kpi:"قرارات معلقة معروضة أولاً بأول"),
        "e15": .init(expertise:"تحليل أداء قنوات يوتيوب وتيك توك", ownership:"يدير أرقام المشاريع وتقاريرها",
            responsibilities:["أرقام صادقة بتاريخها","لا وعود أرباح مضمونة","تنبيه عند انحراف الخطة"],
            works:["تحدي الربح: 12 مشتركاً وحوالي 4 ساعات مشاهدة","MH370 أقوى حلقة أداءً"],
            kpi:"تقارير عند الطلب والفحص اليومي عند الاستئناف"),
        "e16": .init(expertise:"كتابة سكربتات وثائقية إنجليزية بسيطة", ownership:"تدير سكربتات الحلقات التاريخية",
            responsibilities:["هوك في أول 3 ثواني","إنجليزية بسيطة وكلمات كبيرة على الشاشة","حقائق ووثائق حقيقية على الشاشة"],
            works:["سكربت Satoshi المعتمد","بنك قصص تاريخية فايرل"],
            kpi:"استراحة أثناء وقف النشر"),
        "e17": .init(expertise:"موسيقى محيطة أصلية للنوم", ownership:"يدير صوت Nocturne Drift",
            responsibilities:["موسيقى أصلية مختلفة كل فيديو","مستوى صوت هادئ ثابت","لا مقاطع معاد استخدامها"],
            works:["موسيقى الفيديوهين الطويلين","أصوات تشويق للحلقات"],
            kpi:"مقطوعة أصلية لكل فيديو"),
        "e18": .init(expertise:"هويات بصرية وشعارات", ownership:"تدير هوية Bany Studio والقنوات",
            responsibilities:["هوية ثابتة لكل مشروع","فحص القص على الجوال والتلفزيون","لا تعديل أصول مصعب إلا بطلب"],
            works:["هوية Bany Studio كحلي وذهبي","بانر بوصلة آمن لكل الأجهزة"],
            kpi:"هويات مثبتة ومعتمدة"),
        "e19": .init(expertise:"ضبط جودة فيديو مشهداً بمشهد", ownership:"يدير بوابة جودة كل فيديو قبل مصعب",
            responsibilities:["فحص قص وتداخل وخروج عن الإطار","فحص صوت ومزامنة وحقائق","لا ادعاء جودة قبل اعتماد مصعب"],
            works:["قائمة فحص جودة ثابتة","فحص اتجاه الحركة وغلاف الشبكة"],
            kpi:"صفر فيديو يصل مصعب بدون فحص"),
    ]
}

// MARK: - LiveSync (online, linked to the real projects)
// The app fetches status.json from the company repo on launch, on
// pull-to-refresh, and every 60 seconds. Remote values merge over the
// built-in defaults by id. The last successful payload is cached; when
// offline the app clearly labels that it shows cached/built-in data.
// Approvals and tasks created in the app are stored locally and shown as
// "بانتظار المزامنة" — there is no write endpoint yet, so nothing is
// silently claimed to have been sent to the projects.

struct LiveStatus: Decodable {
    var updatedAt: String?
    var departments: [RemoteDepartment]?
    var employees: [RemoteEmployee]?
    var tasks: [RemoteTask]?
    var ideas: [RemoteIdea]?
}
struct RemoteDepartment: Decodable {
    var id: String
    var status: String?
    var summary: String?
    var nextStep: String?
}
struct RemoteEmployee: Decodable {
    var id: String
    var status: String?
    var task: String?
    var nextStep: String?
    var progress: Double?
}
struct RemoteTask: Decodable {
    var id: String?
    var title: String
    var department: String
    var done: Bool?
    var needsApproval: Bool?
}
struct RemoteIdea: Decodable {
    var id: String?
    var title: String
    var detail: String
    var department: String
    var employeeID: String
    var score: Int
    var state: String?
}

extension CompanyStore {
    static let liveURL = URL(string: "https://raw.githubusercontent.com/workadds11-source/mosab-company-ios/main/status.json")!

    /// Fetch + merge now. Safe to call repeatedly; failures keep cached data.
    func syncNow() async {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }
        var request = URLRequest(url: Self.liveURL)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 15
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            let payload = try JSONDecoder().decode(LiveStatus.self, from: data)
            apply(payload)
            UserDefaults.standard.set(data, forKey: cacheKey)
            let now = Date()
            UserDefaults.standard.set(now, forKey: cacheDateKey)
            lastSync = now
            isLive = true
            syncNote = "مباشر — مرتبط بالمشاريع"
        } catch {
            isLive = false
            syncNote = lastSync == nil
                ? "غير متصل — يعرض البيانات المدمجة في التطبيق"
                : "غير متصل — يعرض آخر بيانات محفوظة"
        }
    }

    /// Launch sync + repeat every 60 seconds while the app is open.
    func syncLoop() async {
        await syncNow()
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 60_000_000_000)
            if Task.isCancelled { break }
            await syncNow()
        }
    }

    private func loadCache() {
        guard let data = UserDefaults.standard.data(forKey: cacheKey),
              let payload = try? JSONDecoder().decode(LiveStatus.self, from: data) else { return }
        apply(payload)
        lastSync = UserDefaults.standard.object(forKey: cacheDateKey) as? Date
        isLive = false
        syncNote = "يعرض آخر بيانات محفوظة — جارٍ الاتصال…"
    }

    private func apply(_ payload: LiveStatus) {
        if let remote = payload.departments {
            departments = CompanyData.departments.map { base in
                guard let r = remote.first(where: { $0.id == base.id }) else { return base }
                var d = base
                if let st = r.status, let parsed = WorkStatus(rawValue: st) { d.status = parsed }
                if let v = r.summary { d.summary = v }
                if let v = r.nextStep { d.nextStep = v }
                return d
            }
        }
        if let remote = payload.employees {
            employees = CompanyData.employees.map { base in
                guard let r = remote.first(where: { $0.id == base.id }) else { return base }
                var e = base
                if let st = r.status, let parsed = WorkStatus(rawValue: st) { e.status = parsed }
                if let v = r.task { e.task = v }
                if let v = r.nextStep { e.nextStep = v }
                if let v = r.progress { e.liveProgress = min(100, max(0, v)) }
                return e
            }
        }
        if let remote = payload.tasks {
            let localPending = tasks.filter { $0.pendingSync == true && $0.department != "الإدارة والإجازة" }
            let remoteTasks = remote
                .filter { rt in !localPending.contains(where: { $0.title == rt.title }) }
                .map { rt in TaskItem(id: rt.id.flatMap(UUID.init(uuidString:)) ?? UUID(),
                                       title: rt.title, department: rt.department,
                                       done: rt.done ?? false,
                                       needsApproval: rt.needsApproval ?? false,
                                       pendingSync: false) }
            tasks = localPending + remoteTasks
        }
        if let remote = payload.ideas {
            let localPending = ideas.filter { $0.pendingSync == true && $0.department != "الإدارة والإجازة" }
            let remoteIdeas = remote
                .filter { ri in !localPending.contains(where: { $0.title == ri.title }) }
                .map { ri in IdeaItem(id: ri.id.flatMap(UUID.init(uuidString:)) ?? UUID(),
                                       title: ri.title, detail: ri.detail,
                                       department: ri.department, employeeID: ri.employeeID,
                                       score: ri.score, state: ri.state ?? "pending",
                                       pendingSync: false) }
            ideas = localPending + remoteIdeas
        }
    }

    var lastSyncText: String {
        guard let lastSync else { return "لم تتم مزامنة بعد" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar_SA")
        f.timeZone = TimeZone(identifier: "Asia/Riyadh")
        f.dateFormat = "h:mm:ss a"
        return "آخر مزامنة \(f.string(from: lastSync))"
    }
}
