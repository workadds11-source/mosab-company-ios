import SwiftUI

struct OfficeView: View {
    @EnvironmentObject var store: CompanyStore
    @State private var selected: Employee?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    officeScene
                    liveFeed
                    legend
                    employeeStrip
                }
                .padding()
            }
            .refreshable { await store.syncNow() }
            .background(Theme.navy.opacity(0.06))
            .navigationTitle("شركة مصعب")
            .sheet(item: $selected) { emp in EmployeeDetail(employee: emp) }
        }
    }

    private func riyadhTime(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar_SA")
        f.timeZone = TimeZone(identifier: "Asia/Riyadh"); f.dateFormat = "EEEE، d MMMM — h:mm:ss a"
        return f.string(from: date)
    }
    private var isNight: Bool {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        let h = cal.component(.hour, from: Date()); return h < 6 || h >= 19
    }

    private var header: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isNight ? "مساء الشركة 🌙" : "صباح الشركة ☀️").font(.title2.bold())
                    Text(riyadhTime(timeline.date)).font(.subheadline).foregroundStyle(.secondary)
                    HStack(spacing: 6) {
                        Circle().fill(store.isLive ? .green : .orange).frame(width: 8, height: 8)
                        Text(store.isSyncing ? "جارٍ المزامنة…" : store.syncNote)
                            .font(.caption.bold())
                            .foregroundStyle(store.isLive ? .green : .orange)
                    }
                    Text(store.lastSyncText + (store.pendingSyncCount > 0 ? " • \(store.pendingSyncCount) بانتظار المزامنة" : ""))
                        .font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
                VStack {
                    Text("\(store.effectiveEmployees.filter { $0.status == .working }.count)")
                        .font(.title.bold()).foregroundStyle(.green)
                    Text("شغالين الحين").font(.caption)
                }
                VStack {
                    Text("\(store.ideas.filter { $0.state == "pending" }.count)")
                        .font(.title.bold()).foregroundStyle(.orange)
                    Text("أفكار تنتظرك").font(.caption)
                }
            }
            .padding().background(.background, in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private var officeScene: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !store.animationsOn)) { timeline in
                let t = store.animationsOn ? timeline.date.timeIntervalSinceReferenceDate : 0
                ZStack {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(LinearGradient(colors: [Theme.navy, Color(red: 0.10, green: 0.18, blue: 0.34)],
                                             startPoint: .top, endPoint: .bottom))
                    ForEach(store.departments) { dept in
                        room(dept, size: geo.size)
                    }
                    ForEach(Array(store.effectiveEmployees.enumerated()), id: \.element.id) { idx, emp in
                        marker(emp, index: idx, time: t, size: geo.size)
                    }
                }
            }
        }
        .frame(height: 560)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.gold.opacity(0.5), lineWidth: 1))
    }

    private func room(_ dept: Department, size: CGSize) -> some View {
        let w = dept.roomW * size.width, h = dept.roomH * size.height
        let staff = store.effectiveEmployees.filter { $0.departmentID == dept.id }
        let working = staff.filter { $0.status == .working }.count
        let activeTasks = store.activeTaskCount(departmentName: dept.name)
        return ZStack(alignment: .topLeading) {
            // Isometric floor with walls
            Path { p in
                p.move(to: CGPoint(x: 10, y: 0)); p.addLine(to: CGPoint(x: w, y: 12))
                p.addLine(to: CGPoint(x: w - 10, y: h)); p.addLine(to: CGPoint(x: 0, y: h - 12)); p.closeSubpath()
            }
            .fill(dept.color.opacity(dept.status == .stopped ? 0.10 : 0.26))
            .overlay(Path { p in
                p.move(to: CGPoint(x: 10, y: 0)); p.addLine(to: CGPoint(x: w, y: 12))
                p.addLine(to: CGPoint(x: w - 10, y: h)); p.addLine(to: CGPoint(x: 0, y: h - 12)); p.closeSubpath()
            }.stroke(dept.color.opacity(0.9), lineWidth: 2))
            // Back wall band
            Rectangle().fill(dept.color.opacity(0.35))
                .frame(width: w - 16, height: 5)
                .offset(x: 8, y: 14)
            // Desks with glowing monitors
            ForEach(0..<3, id: \.self) { i in
                ZStack {
                    RoundedRectangle(cornerRadius: 4).fill(.white.opacity(0.8))
                        .frame(width: 28, height: 14)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(working > 0 ? Color.cyan.opacity(0.9) : Color.gray.opacity(0.5))
                        .frame(width: 16, height: 9).offset(y: -8)
                }
                .offset(x: 14 + CGFloat(i) * max(0, (w - 56)) / 2, y: h - 34)
            }
            if dept.id == "coffee" {
                HStack(spacing: 10) {
                    Label("كوفي", systemImage: "cup.and.saucer.fill")
                    Label("ألعاب", systemImage: "gamecontroller.fill")
                }
                .font(.caption2.bold()).foregroundStyle(.white.opacity(0.9))
                .offset(x: 12, y: h - 58)
            }
            if dept.id == "manager" {
                Label("اجتماعات وموافقات", systemImage: "person.3.fill")
                    .font(.caption2.bold()).foregroundStyle(.white.opacity(0.9))
                    .offset(x: 12, y: h - 58)
            }
            VStack(alignment: .leading, spacing: 3) {
                Label(dept.name, systemImage: dept.icon)
                    .font(.caption2.bold()).foregroundStyle(.white).lineLimit(1)
                HStack(spacing: 4) {
                    Text(dept.status.rawValue).font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(dept.status.color, in: Capsule()).foregroundStyle(.white)
                    Text("\(working) شغال • \(activeTasks) مهمة")
                        .font(.system(size: 9)).foregroundStyle(.white.opacity(0.9))
                }
            }
            .padding(7)
        }
        .frame(width: w, height: h)
        .position(x: (dept.roomX + dept.roomW / 2) * size.width,
                  y: (dept.roomY + dept.roomH / 2) * size.height)
    }

    // Live movement: desk -> coffee/games/meeting -> back, by status.
    private func position(_ emp: Employee, index: Int, time: Double)
        -> (x: Double, y: Double, moving: Bool, atDesk: Bool) {
        let desk = (emp.deskX, emp.deskY)
        let coffee = (0.60 + Double(index % 4) * 0.055, 0.84 + Double(index % 2) * 0.04)
        let games = (0.85 + Double(index % 3) * 0.04, 0.80 + Double(index % 2) * 0.05)
        let meeting = (0.45 + Double(index % 3) * 0.045, 0.16)
        let period = 48.0
        let local = (time + Double(index) * 7.3).truncatingRemainder(dividingBy: period) / period
        func go(_ a: (Double, Double), _ b: (Double, Double), _ f: Double)
            -> (Double, Double, Bool, Bool) {
            let s = f * f * (3 - 2 * f)
            return (a.0 + (b.0 - a.0) * s, a.1 + (b.1 - a.1) * s, true, false)
        }
        func stay(_ a: (Double, Double), desk: Bool) -> (Double, Double, Bool, Bool) {
            (a.0, a.1, false, desk)
        }
        switch emp.status {
        case .working:
            if local < 0.62 { return stay(desk, desk: true) }
            if local < 0.72 { return go(desk, coffee, (local - 0.62) / 0.10) }
            if local < 0.82 { return stay(coffee, desk: false) }
            if local < 0.92 { return go(coffee, desk, (local - 0.82) / 0.10) }
            return stay(desk, desk: true)
        case .waiting:
            if local < 0.40 { return stay(desk, desk: true) }
            if local < 0.50 { return go(desk, meeting, (local - 0.40) / 0.10) }
            if local < 0.65 { return stay(meeting, desk: false) }
            if local < 0.75 { return go(meeting, desk, (local - 0.65) / 0.10) }
            return stay(desk, desk: true)
        case .idle:
            let spot = index % 2 == 0 ? coffee : games
            if local < 0.15 { return stay(desk, desk: true) }
            if local < 0.30 { return go(desk, spot, (local - 0.15) / 0.15) }
            if local < 0.70 { return stay(spot, desk: false) }
            if local < 0.85 { return go(spot, desk, (local - 0.70) / 0.15) }
            return stay(desk, desk: true)
        case .stopped:
            let spot = index % 2 == 0 ? games : coffee
            if local < 0.20 { return stay(desk, desk: true) }
            if local < 0.35 { return go(desk, spot, (local - 0.20) / 0.15) }
            if local < 0.85 { return stay(spot, desk: false) }
            return go(spot, desk, (local - 0.85) / 0.15)
        }
    }

    private func marker(_ emp: Employee, index: Int, time: Double, size: CGSize) -> some View {
        let pos = position(emp, index: index, time: time)
        let progress = store.liveProgress(emp, time: time)
        let bubble = store.animationsOn ? store.bubbleText(emp, time: time, index: index) : nil
        let typing = pos.atDesk && emp.status == .working
        let bob = pos.moving ? abs(sin(time * 7 + Double(index))) * 3 : sin(time * 2.5 + Double(index)) * 1.2
        let armSwing = typing ? sin(time * 11 + Double(index) * 2) * 14
            : (pos.moving ? sin(time * 7 + Double(index)) * 24 : 6)
        let legSwing = pos.moving ? sin(time * 7 + Double(index)) * 26 : 4
        let deptColor = store.dept(emp.departmentID).color
        return Button { selected = emp } label: {
            VStack(spacing: 1) {
                ZStack {
                    if let bubble {
                        Text(bubble)
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(Theme.navy)
                            .lineLimit(1)
                            .padding(.horizontal, 6).padding(.vertical, 3)
                            .background(.white, in: Capsule())
                            .shadow(radius: 2)
                    }
                }
                .frame(height: 17)
                // Little live figure: head, body, typing arms, walking legs
                ZStack {
                    Capsule().fill(deptColor.opacity(0.85))
                        .frame(width: 5, height: 13)
                        .rotationEffect(.degrees(legSwing), anchor: .top)
                        .offset(x: -4, y: 17)
                    Capsule().fill(deptColor.opacity(0.85))
                        .frame(width: 5, height: 13)
                        .rotationEffect(.degrees(-legSwing), anchor: .top)
                        .offset(x: 4, y: 17)
                    RoundedRectangle(cornerRadius: 6).fill(deptColor)
                        .frame(width: 17, height: 19).offset(y: 6)
                    Capsule().fill(deptColor.opacity(0.9))
                        .frame(width: 4.5, height: 12)
                        .rotationEffect(.degrees(armSwing), anchor: .top)
                        .offset(x: -11, y: 3)
                    Capsule().fill(deptColor.opacity(0.9))
                        .frame(width: 4.5, height: 12)
                        .rotationEffect(.degrees(-armSwing), anchor: .top)
                        .offset(x: 11, y: 3)
                    Circle().fill(Color(red: 0.98, green: 0.85, blue: 0.70))
                        .frame(width: 16, height: 16).offset(y: -10)
                        .overlay(Text(emp.initials).font(.system(size: 8, weight: .bold))
                            .foregroundStyle(Theme.navy).offset(y: -10))
                    if typing {
                        RoundedRectangle(cornerRadius: 2).fill(Color.cyan.opacity(0.95))
                            .frame(width: 15, height: 9).offset(y: 13)
                            .overlay(RoundedRectangle(cornerRadius: 2)
                                .stroke(.white.opacity(0.8), lineWidth: 0.7).frame(width: 15, height: 9).offset(y: 13))
                    }
                    Circle().fill(emp.status.color).frame(width: 8, height: 8)
                        .overlay(Circle().stroke(.white, lineWidth: 1.2))
                        .offset(x: 11, y: -16)
                }
                .frame(width: 34, height: 42)
                Text(emp.name).font(.system(size: 9, weight: .semibold)).foregroundStyle(.white)
                    .shadow(radius: 2)
                if emp.status == .working {
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.35)).frame(width: 34, height: 4)
                        Capsule().fill(.green).frame(width: 34 * progress / 100, height: 4)
                    }
                    Text("\(Int(progress))٪").font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.green).shadow(radius: 2)
                }
            }
        }
        .buttonStyle(.plain)
        .position(x: min(max(pos.x, 0.07), 0.93) * size.width,
                  y: min(max(pos.y, 0.09), 0.94) * size.height - bob)
        .accessibilityLabel("\(emp.name)، \(emp.role)، \(emp.status.rawValue)، \(emp.task)")
    }

    private var liveFeed: some View {
        TimelineView(.periodic(from: .now, by: 4)) { timeline in
            let active = store.effectiveEmployees.filter { $0.status == .working || $0.status == .waiting }
            let idx = active.isEmpty ? 0 : Int(timeline.date.timeIntervalSinceReferenceDate / 4) % active.count
            HStack(spacing: 8) {
                Circle().fill(.red).frame(width: 8, height: 8)
                Text("مباشر").font(.caption.bold()).foregroundStyle(.red)
                if active.indices.contains(idx) {
                    let emp = active[idx]
                    Text("\(emp.name) (\(store.dept(emp.departmentID).name)): \(emp.task)")
                        .font(.caption).lineLimit(2)
                } else {
                    Text("لا نشاط حالياً").font(.caption)
                }
                Spacer()
            }
            .padding(10)
            .background(.background, in: RoundedRectangle(cornerRadius: 14))
        }
    }

    private var legend: some View {
        HStack(spacing: 14) {
            ForEach(WorkStatus.allCases, id: \.self) { s in
                Label(s.rawValue, systemImage: s.icon).font(.caption)
                    .foregroundStyle(s.color)
            }
        }
        .frame(maxWidth: .infinity).padding(.vertical, 8)
        .background(.background, in: RoundedRectangle(cornerRadius: 14))
    }

    private var employeeStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("الفريق — اضغط على أي موظف").font(.headline)
            ForEach(store.effectiveEmployees) { emp in
                Button { selected = emp } label: {
                    HStack(spacing: 12) {
                        Circle().fill(store.dept(emp.departmentID).color)
                            .frame(width: 42, height: 42)
                            .overlay(Text(emp.initials).bold().foregroundStyle(.white))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(emp.name).font(.body.bold()).foregroundStyle(.primary)
                            Text("\(emp.role) • \(store.dept(emp.departmentID).name)")
                                .font(.caption).foregroundStyle(.secondary)
                            Text(CompanyData.profile(emp).expertise).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                            Text(emp.task).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer()
                        Label(emp.status.rawValue, systemImage: emp.status.icon)
                            .font(.caption.bold()).foregroundStyle(emp.status.color)
                    }
                    .padding(10).background(.background, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct EmployeeDetail: View {
    let employee: Employee
    @EnvironmentObject var store: CompanyStore
    @Environment(\.dismiss) var dismiss
    var body: some View {
        let emp = store.effective(employee)
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Circle().fill(store.dept(emp.departmentID).color)
                            .frame(width: 64, height: 64)
                            .overlay(Text(emp.initials).font(.title.bold()).foregroundStyle(.white))
                        VStack(alignment: .leading) {
                            Text(emp.name).font(.title2.bold())
                            Text(emp.role).foregroundStyle(.secondary)
                            Label(emp.status.rawValue, systemImage: emp.status.icon)
                                .foregroundStyle(emp.status.color).bold()
                        }
                    }
                }
                Section("القسم") { Text(store.dept(emp.departmentID).name) }
                Section("خبرته ويدير إيش") {
                    let profile = CompanyData.profile(emp)
                    LabeledContent("الخبرة", value: profile.expertise)
                    LabeledContent("يدير", value: profile.ownership)
                    LabeledContent("مؤشر الأداء", value: profile.kpi)
                }
                Section("مسؤولياته") {
                    ForEach(CompanyData.profile(emp).responsibilities, id: \.self) { item in
                        Label(item, systemImage: "checkmark.circle")
                    }
                }
                Section("أعماله ومخرجاته") {
                    ForEach(CompanyData.profile(emp).works, id: \.self) { item in
                        Label(item, systemImage: "doc.text.fill")
                    }
                }
                Section("يسوي الحين — مباشر") {
                    Text(emp.task)
                    TimelineView(.animation(minimumInterval: 0.25, paused: !store.animationsOn)) { timeline in
                        let t = timeline.date.timeIntervalSinceReferenceDate
                        let progress = store.liveProgress(emp, time: t)
                        VStack(alignment: .leading, spacing: 6) {
                            ProgressView(value: progress, total: 100)
                                .tint(emp.status == .working ? .green : .orange)
                            Text(emp.status == .working
                                 ? "التقدم \(Int(progress))٪ ويزيد وهو شغال"
                                 : "التقدم \(Int(progress))٪")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Section("الخطوة الجاية") { Text(emp.nextStep) }
                let pending = store.ideas.filter { $0.employeeID == emp.id && $0.state == "pending" }
                if !pending.isEmpty {
                    Section("فكرة تنتظر موافقتك") {
                        ForEach(pending) { idea in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(idea.title).bold()
                                Text(idea.detail).font(.caption).foregroundStyle(.secondary)
                                Text("نسبة النجاح المتوقعة \(idea.score)٪")
                                    .font(.caption.bold()).foregroundStyle(.orange)
                                HStack {
                                    Button("اعتماد ✅") { store.approveIdea(idea) }
                                        .buttonStyle(.borderedProminent)
                                    Button("رفض") { store.rejectIdea(idea) }
                                        .buttonStyle(.bordered)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(emp.name)
            .toolbar { Button("تم") { dismiss() } }
        }
        .presentationDetents([.medium, .large])
    }
}
