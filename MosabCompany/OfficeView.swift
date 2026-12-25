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
            .premiumBackground()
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
                    Text(isNight ? "مساء الشركة 🌙" : "صباح الشركة ☀️").font(.title2.bold()).foregroundStyle(.white)
                    Text(riyadhTime(timeline.date)).font(.subheadline).foregroundStyle(.white.opacity(0.7))
                    HStack(spacing: 6) {
                        Circle().fill(store.isLive ? .green : .orange).frame(width: 8, height: 8)
                        Text(store.isSyncing ? "جارٍ المزامنة…" : store.syncNote)
                            .font(.caption.bold())
                            .foregroundStyle(store.isLive ? .green : .orange)
                    }
                    Text(store.lastSyncText + (store.pendingSyncCount > 0 ? " • \(store.pendingSyncCount) بانتظار المزامنة" : ""))
                        .font(.caption2).foregroundStyle(.white.opacity(0.6))
                }
                Spacer()
                VStack {
                    Text("\(store.effectiveEmployees.filter { $0.status == .working }.count)")
                        .font(.title.bold()).foregroundStyle(.green)
                    Text("شغالين الحين").font(.caption).foregroundStyle(.white.opacity(0.7))
                }
                VStack {
                    Text("\(store.ideas.filter { $0.state == "pending" }.count)")
                        .font(.title.bold()).foregroundStyle(.orange)
                    Text("أفكار تنتظرك").font(.caption).foregroundStyle(.white.opacity(0.7))
                }
            }
            .padding(18).glassCard(radius: 28)
        }
    }

    // MARK: - Professional top-down office floor plan
    // Aligned grid rooms (no skew, no overlap), walls with door gaps,
    // desks/chairs/monitors, plants, coffee + games corner, employees
    // seated at their own desks or walking the corridors. At most two
    // speech bubbles at a time. Pinch to zoom, drag to pan, double-tap reset.
    @State private var zoom: CGFloat = 1
    @State private var zoomAnchor: CGFloat = 1
    @State private var pan: CGSize = .zero
    @State private var panAnchor: CGSize = .zero

    private func roomRect(_ id: String) -> CGRect {
        // normalized rects in the scene canvas
        switch id {
        case "manager":  return CGRect(x: 0.03, y: 0.012, width: 0.94, height: 0.138)
        case "apps":     return CGRect(x: 0.03, y: 0.165, width: 0.455, height: 0.185)
        case "nocturne": return CGRect(x: 0.515, y: 0.165, width: 0.455, height: 0.185)
        case "strange":  return CGRect(x: 0.03, y: 0.365, width: 0.455, height: 0.185)
        case "canva":    return CGRect(x: 0.515, y: 0.365, width: 0.455, height: 0.185)
        case "kdp":      return CGRect(x: 0.03, y: 0.565, width: 0.455, height: 0.185)
        default:         return CGRect(x: 0.03, y: 0.765, width: 0.94, height: 0.223) // coffee
        }
    }

    private var officeScene: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !store.animationsOn)) { timeline in
                let t = store.animationsOn ? timeline.date.timeIntervalSinceReferenceDate : 0
                ZStack {
                    // Building slab + corridor floor
                    RoundedRectangle(cornerRadius: 18)
                        .fill(Color(red: 0.13, green: 0.16, blue: 0.22))
                    corridor(size: geo.size)
                    ForEach(store.departments) { dept in
                        room(dept, size: geo.size, time: t)
                    }
                    ForEach(Array(store.effectiveEmployees.enumerated()), id: \.element.id) { idx, emp in
                        marker(emp, index: idx, time: t, size: geo.size)
                    }
                }
                .scaleEffect(zoom)
                .offset(pan)
                .contentShape(Rectangle())
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            zoom = min(2.6, max(1, zoomAnchor * value))
                            if zoom <= 1.01 { pan = .zero }
                        }
                        .onEnded { _ in zoomAnchor = zoom }
                )
                .simultaneousGesture(
                    DragGesture(minimumDistance: 12)
                        .onChanged { value in
                            guard zoom > 1.05 else { return }
                            let limitX = geo.size.width * (zoom - 1) / 2
                            let limitY = geo.size.height * (zoom - 1) / 2
                            pan = CGSize(
                                width: min(limitX, max(-limitX, panAnchor.width + value.translation.width)),
                                height: min(limitY, max(-limitY, panAnchor.height + value.translation.height)))
                        }
                        .onEnded { _ in panAnchor = pan }
                )
                .onTapGesture(count: 2) {
                    withAnimation(.spring(response: 0.35)) {
                        zoom = 1; zoomAnchor = 1; pan = .zero; panAnchor = .zero
                    }
                }
            }
        }
        .frame(height: 660)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Theme.gold.opacity(0.55), lineWidth: 1))
        .shadow(color: .black.opacity(0.4), radius: 16, y: 8)
        .overlay(alignment: .topLeading) {
            if zoom > 1.05 {
                Text("اضغط مرتين للرجوع")
                    .font(.caption2.bold()).foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.black.opacity(0.55), in: Capsule())
                    .padding(8)
            }
        }
    }

    private func corridor(size: CGSize) -> some View {
        ZStack {
            // central spine + horizontal walkways, subtle tile lines
            Rectangle().fill(Color.white.opacity(0.05))
                .frame(width: size.width * 0.03, height: size.height * 0.60)
                .position(x: size.width * 0.5, y: size.height * 0.455)
            ForEach([0.1575, 0.3575, 0.5575, 0.7575], id: \.self) { y in
                Rectangle().fill(Color.white.opacity(0.05))
                    .frame(width: size.width * 0.94, height: size.height * 0.015)
                    .position(x: size.width * 0.5, y: size.height * y)
            }
            plant.position(x: size.width * 0.5, y: size.height * 0.1575)
            plant.position(x: size.width * 0.5, y: size.height * 0.7575)
        }
    }

    private var plant: some View {
        ZStack {
            Circle().fill(Color(red: 0.55, green: 0.35, blue: 0.20)).frame(width: 11, height: 11)
            ForEach(0..<5, id: \.self) { i in
                Capsule().fill(Color(red: 0.16, green: 0.55, blue: 0.28))
                    .frame(width: 4, height: 11)
                    .offset(y: -5)
                    .rotationEffect(.degrees(Double(i) * 72))
            }
            Circle().fill(Color(red: 0.20, green: 0.65, blue: 0.32)).frame(width: 6, height: 6)
        }
        .frame(width: 18, height: 18)
    }

    private func room(_ dept: Department, size: CGSize, time: Double) -> some View {
        let r = roomRect(dept.id)
        let w = r.width * size.width, h = r.height * size.height
        let staff = store.effectiveEmployees.filter { $0.departmentID == dept.id }
        let working = staff.filter { $0.status == .working }.count
        let activeTasks = store.activeTaskCount(departmentName: dept.name)
        let floor = dept.status == .stopped
            ? Color(red: 0.20, green: 0.21, blue: 0.25)
            : Color(red: 0.93, green: 0.90, blue: 0.84)
        return ZStack(alignment: .topLeading) {
            // Floor with plank lines
            RoundedRectangle(cornerRadius: 6).fill(floor)
            VStack(spacing: 0) {
                ForEach(0..<6, id: \.self) { _ in
                    Rectangle().fill(Color.black.opacity(0.05)).frame(height: 1)
                    Spacer(minLength: 0)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 6))
            // Rug
            RoundedRectangle(cornerRadius: 8)
                .fill(dept.color.opacity(dept.status == .stopped ? 0.10 : 0.16))
                .frame(width: w * 0.72, height: h * 0.44)
                .position(x: w / 2, y: h * 0.68)
            // Walls (thick, with a door gap on the corridor side)
            RoundedRectangle(cornerRadius: 6)
                .stroke(dept.color.opacity(0.95), lineWidth: 3)
            Rectangle().fill(floor)
                .frame(width: 26, height: 5)
                .position(x: dept.id == "manager" || dept.id == "coffee" ? w * 0.5 : (r.minX < 0.5 ? w - 1 : 1),
                          y: dept.id == "coffee" ? 1 : h - 1)
            // Header band: name + status + counts, never overlapping staff
            HStack(spacing: 5) {
                Image(systemName: dept.icon).font(.system(size: 10, weight: .bold))
                Text(dept.name).font(.system(size: 10.5, weight: .bold)).lineLimit(1)
                Spacer(minLength: 2)
                Text(dept.status.rawValue).font(.system(size: 8, weight: .bold))
                    .padding(.horizontal, 5).padding(.vertical, 2)
                    .background(dept.status.color, in: Capsule()).foregroundStyle(.white)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 7).frame(width: w, height: 24)
            .background(dept.color.opacity(dept.status == .stopped ? 0.55 : 0.92))
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 6, topTrailingRadius: 6))
            Text("\(working) شغال • \(activeTasks) مهمة")
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(dept.status == .stopped ? .white.opacity(0.75) : Color.black.opacity(0.55))
                .offset(x: 8, y: 27)
            roomFurniture(dept, w: w, h: h, staffCount: staff.count, working: working, time: time)
            plant.position(x: 13, y: h - 12)
            plant.position(x: w - 13, y: 36)
        }
        .frame(width: w, height: h)
        .position(x: (r.minX + r.width / 2) * size.width,
                  y: (r.minY + r.height / 2) * size.height)
    }

    @ViewBuilder
    private func roomFurniture(_ dept: Department, w: CGFloat, h: CGFloat,
                               staffCount: Int, working: Int, time: Double) -> some View {
        if dept.id == "coffee" {
            // Counter with coffee machine, sofa, TV + console, beanbags
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 4).fill(Color(red: 0.45, green: 0.30, blue: 0.18))
                    .frame(width: w * 0.30, height: 16)
                    .overlay(Image(systemName: "cup.and.saucer.fill")
                        .font(.system(size: 10)).foregroundStyle(.white))
                RoundedRectangle(cornerRadius: 3).fill(Color.black.opacity(0.85))
                    .frame(width: 34, height: 20)
                    .overlay(Image(systemName: "gamecontroller.fill")
                        .font(.system(size: 10)).foregroundStyle(.cyan))
                RoundedRectangle(cornerRadius: 6).fill(Color(red: 0.25, green: 0.45, blue: 0.65))
                    .frame(width: w * 0.26, height: 15)
            }
            .position(x: w / 2, y: 42)
            ForEach(0..<3, id: \.self) { i in
                Ellipse().fill([Color.pink, Color.orange, Color.purple][i].opacity(0.75))
                    .frame(width: 26, height: 15)
                    .position(x: w * (0.22 + Double(i) * 0.28), y: h - 16)
            }
        } else if dept.id == "manager" {
            // Meeting table with papers + laptop, whiteboard on the wall
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(red: 0.50, green: 0.34, blue: 0.20))
                .frame(width: w * 0.46, height: 30)
                .overlay(HStack(spacing: 8) {
                    Image(systemName: "doc.text.fill").foregroundStyle(.white.opacity(0.9))
                    Image(systemName: "laptopcomputer").foregroundStyle(.white.opacity(0.9))
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.gold)
                }.font(.system(size: 11)))
                .position(x: w / 2, y: h * 0.66)
            RoundedRectangle(cornerRadius: 3).fill(.white)
                .frame(width: 44, height: 14)
                .overlay(Text("موافقات").font(.system(size: 7, weight: .bold)).foregroundStyle(Theme.navy))
                .position(x: w * 0.16, y: 42)
        } else {
            // One desk + chair + monitor per staff member, aligned grid
            ForEach(0..<max(staffCount, 1), id: \.self) { i in
                let slot = deskSlot(dept.id, index: i, count: max(staffCount, 1))
                deskUnit(lit: working > 0, color: dept.color)
                    .position(x: slot.x * w, y: slot.y * h)
            }
            // Shelf with binders
            HStack(spacing: 2) {
                ForEach(0..<5, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 1)
                        .fill([Color.red, .blue, .green, .orange, .purple][i].opacity(0.8))
                        .frame(width: 4, height: 12)
                }
            }
            .padding(3).background(Color(red: 0.45, green: 0.30, blue: 0.18), in: RoundedRectangle(cornerRadius: 2))
            .position(x: w - 22, y: h - 14)
        }
    }

    private func deskUnit(lit: Bool, color: Color) -> some View {
        ZStack {
            // Chair behind desk
            RoundedRectangle(cornerRadius: 5).fill(Color(red: 0.22, green: 0.24, blue: 0.30))
                .frame(width: 20, height: 16).offset(y: 13)
            // Desk top
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(red: 0.72, green: 0.55, blue: 0.38))
                .frame(width: 46, height: 20)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.black.opacity(0.18), lineWidth: 1))
            // Monitor with code lines
            RoundedRectangle(cornerRadius: 2).fill(Color.black.opacity(0.9))
                .frame(width: 24, height: 15).offset(y: -9)
                .overlay(
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(0..<3, id: \.self) { _ in
                            Capsule().fill(lit ? Color.cyan : Color.gray.opacity(0.6))
                                .frame(width: 14, height: 2)
                        }
                    }.offset(y: -9))
            // Keyboard + mug + papers
            RoundedRectangle(cornerRadius: 1.5).fill(.white.opacity(0.9))
                .frame(width: 18, height: 5).offset(y: 4)
            Circle().fill(color).frame(width: 6, height: 6).offset(x: 17, y: 3)
            RoundedRectangle(cornerRadius: 1).fill(.white)
                .frame(width: 9, height: 12).rotationEffect(.degrees(-8)).offset(x: -16, y: 2)
        }
        .frame(width: 48, height: 44)
    }

    // Desk slot (relative to room) — same grid the furniture uses.
    private func deskSlot(_ deptID: String, index: Int, count: Int) -> CGPoint {
        if deptID == "manager" {
            let xs: [CGFloat] = [0.24, 0.5, 0.76]
            return CGPoint(x: xs[min(index, 2)], y: 0.66)
        }
        switch count {
        case 1: return CGPoint(x: 0.5, y: 0.66)
        case 2: return CGPoint(x: index == 0 ? 0.30 : 0.70, y: 0.66)
        case 3: return CGPoint(x: [0.22, 0.5, 0.78][min(index, 2)], y: 0.66)
        default:
            let pts: [CGPoint] = [.init(x: 0.28, y: 0.54), .init(x: 0.72, y: 0.54),
                                  .init(x: 0.28, y: 0.84), .init(x: 0.72, y: 0.84)]
            return pts[min(index, 3)]
        }
    }

    private func deskPoint(_ emp: Employee) -> CGPoint {
        let staff = store.effectiveEmployees.filter { $0.departmentID == emp.departmentID }
        let idx = staff.firstIndex(where: { $0.id == emp.id }) ?? 0
        let r = roomRect(emp.departmentID)
        let slot = deskSlot(emp.departmentID, index: idx, count: max(staff.count, 1))
        // Employee sits just below the desk top, in front of the monitor
        return CGPoint(x: r.minX + slot.x * r.width,
                       y: r.minY + slot.y * r.height + 0.018)
    }

    private func coffeePoint(index: Int) -> CGPoint {
        let r = roomRect("coffee")
        let slot = (index * 7) % 10
        let col = slot % 5, row = slot / 5
        return CGPoint(x: r.minX + (0.14 + Double(col) * 0.18) * r.width,
                       y: r.minY + (row == 0 ? 0.52 : 0.80) * r.height)
    }

    private func meetingPoint(index: Int) -> CGPoint {
        let r = roomRect("manager")
        let slot = index % 4
        return CGPoint(x: r.minX + (0.30 + Double(slot) * 0.135) * r.width,
                       y: r.minY + 0.86 * r.height)
    }

    private func doorPoint(_ deptID: String) -> CGPoint {
        let r = roomRect(deptID)
        if deptID == "manager" { return CGPoint(x: 0.5, y: r.maxY + 0.008) }
        if deptID == "coffee" { return CGPoint(x: 0.5, y: r.minY - 0.008) }
        return CGPoint(x: r.minX < 0.5 ? 0.5 : 0.5, y: r.maxY + 0.008)
    }

    // Walk along corridors: desk -> door -> spine -> target door -> slot.
    private func walkPath(from: CGPoint, fromDept: String,
                          to: CGPoint, toDept: String, fraction: Double) -> CGPoint {
        let points: [CGPoint] = [from, doorPoint(fromDept),
                                 CGPoint(x: 0.5, y: doorPoint(toDept).y),
                                 doorPoint(toDept), to]
        var lengths: [Double] = []
        var total = 0.0
        for i in 1..<points.count {
            let d = hypot(Double(points[i].x - points[i - 1].x),
                          Double(points[i].y - points[i - 1].y))
            lengths.append(d); total += d
        }
        guard total > 0 else { return to }
        var remaining = min(1, max(0, fraction)) * total
        for i in 1..<points.count {
            let d = lengths[i - 1]
            if remaining <= d {
                let f = d == 0 ? 0 : remaining / d
                return CGPoint(x: points[i - 1].x + (points[i].x - points[i - 1].x) * f,
                               y: points[i - 1].y + (points[i].y - points[i - 1].y) * f)
            }
            remaining -= d
        }
        return to
    }

    // Live movement by status, thinned so rooms/corridors never crowd.
    private func position(_ emp: Employee, index: Int, time: Double)
        -> (point: CGPoint, moving: Bool, atDesk: Bool) {
        let desk = deskPoint(emp)
        let period = 56.0
        let cycleTime = time + Double(index) * 11.7
        let cycle = Int(cycleTime / period)
        let local = cycleTime.truncatingRemainder(dividingBy: period) / period
        func trip(to target: CGPoint, toDept: String,
                  goStart: Double, arrive: Double, leave: Double, back: Double)
            -> (CGPoint, Bool, Bool)? {
            if local < goStart || local >= back { return nil }
            if local < arrive {
                let f = (local - goStart) / (arrive - goStart)
                return (walkPath(from: desk, fromDept: emp.departmentID,
                                 to: target, toDept: toDept, fraction: f), true, false)
            }
            if local < leave { return (target, false, false) }
            let f = (local - leave) / (back - leave)
            return (walkPath(from: target, fromDept: toDept,
                             to: desk, toDept: emp.departmentID, fraction: f), true, false)
        }
        switch emp.status {
        case .working:
            // Only a third of working staff take a coffee break each cycle.
            if (index + cycle) % 3 == 0,
               let p = trip(to: coffeePoint(index: index), toDept: "coffee",
                            goStart: 0.66, arrive: 0.76, leave: 0.88, back: 0.98) { return p }
        case .waiting:
            if (index + cycle) % 2 == 0,
               let p = trip(to: meetingPoint(index: index), toDept: "manager",
                            goStart: 0.30, arrive: 0.42, leave: 0.62, back: 0.74) { return p }
        case .idle, .stopped:
            // Half rest in coffee/games, half stay at their desk, alternating.
            if (index + cycle) % 2 == 0 {
                if local < 0.12 {
                    let f = local / 0.12
                    return (walkPath(from: desk, fromDept: emp.departmentID,
                                     to: coffeePoint(index: index), toDept: "coffee",
                                     fraction: f), true, false)
                }
                if local < 0.88 { return (coffeePoint(index: index), false, false) }
                let f = (local - 0.88) / 0.12
                return (walkPath(from: coffeePoint(index: index), fromDept: "coffee",
                                 to: desk, toDept: emp.departmentID, fraction: f), true, false)
            }
        }
        return (desk, false, true)
    }

    // At most two bubbles scene-wide, rotating every 6 seconds.
    private func bubble(for emp: Employee, index: Int, time: Double) -> String? {
        guard store.animationsOn else { return nil }
        let candidates = store.effectiveEmployees.enumerated()
            .filter { $0.element.status == .working || $0.element.status == .waiting }
            .map { $0.offset }
        guard candidates.contains(index) else { return nil }
        let slot = Int(time / 6)
        let first = candidates[slot % candidates.count]
        let second = candidates[(slot + max(1, candidates.count / 2)) % candidates.count]
        guard index == first || index == second else { return nil }
        return store.bubbleText(emp, time: time, index: index)
            ?? (emp.status == .working
                ? "أشتغل الحين ⚡ \(Int(store.liveProgress(emp, time: time)))٪"
                : "بانتظار موافقتك")
    }

    private static let skinTones: [Color] = [
        Color(red: 0.98, green: 0.85, blue: 0.70), Color(red: 0.87, green: 0.65, blue: 0.47),
        Color(red: 0.65, green: 0.44, blue: 0.30), Color(red: 0.45, green: 0.30, blue: 0.20),
    ]
    private static let hairColors: [Color] = [.black, .brown, Color(red: 0.25, green: 0.15, blue: 0.08), .gray]

    private func marker(_ emp: Employee, index: Int, time: Double, size: CGSize) -> some View {
        let pos = position(emp, index: index, time: time)
        let progress = store.liveProgress(emp, time: time)
        let bubbleText = bubble(for: emp, index: index, time: time)
        let typing = pos.atDesk && emp.status == .working
        let bob = pos.moving ? abs(sin(time * 7 + Double(index))) * 2.5
            : sin(time * 2.2 + Double(index)) * 0.8
        let armSwing = typing ? sin(time * 11 + Double(index) * 2) * 10
            : (pos.moving ? sin(time * 7 + Double(index)) * 22 : 5)
        let legSwing = pos.moving ? sin(time * 7 + Double(index)) * 24 : 3
        let deptColor = store.dept(emp.departmentID).color
        let skin = Self.skinTones[index % Self.skinTones.count]
        let hair = Self.hairColors[(index / 2) % Self.hairColors.count]
        return Button { selected = emp } label: {
            VStack(spacing: 1) {
                ZStack {
                    if let bubbleText {
                        Text(bubbleText)
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(Theme.navy)
                            .lineLimit(1)
                            .padding(.horizontal, 6).padding(.vertical, 3)
                            .background(.white, in: Capsule())
                            .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                    }
                }
                .frame(height: 16)
                ZStack {
                    Ellipse().fill(Color.black.opacity(0.22))
                        .frame(width: 22, height: 6).offset(y: 21)
                    // Legs + shoes
                    Capsule().fill(Color(red: 0.20, green: 0.22, blue: 0.32))
                        .frame(width: 5, height: 12)
                        .rotationEffect(.degrees(legSwing), anchor: .top)
                        .offset(x: -4, y: 14)
                    Capsule().fill(Color(red: 0.20, green: 0.22, blue: 0.32))
                        .frame(width: 5, height: 12)
                        .rotationEffect(.degrees(-legSwing), anchor: .top)
                        .offset(x: 4, y: 14)
                    // Torso (dept shirt) with collar
                    RoundedRectangle(cornerRadius: 6).fill(deptColor)
                        .frame(width: 17, height: 18).offset(y: 5)
                    Capsule().fill(.white.opacity(0.85)).frame(width: 7, height: 3).offset(y: -3)
                    // Arms reaching to keyboard when typing
                    Capsule().fill(deptColor.opacity(0.92))
                        .frame(width: 4.5, height: 12)
                        .rotationEffect(.degrees(typing ? 38 + armSwing : armSwing), anchor: .top)
                        .offset(x: -10.5, y: 2)
                    Capsule().fill(deptColor.opacity(0.92))
                        .frame(width: 4.5, height: 12)
                        .rotationEffect(.degrees(typing ? -38 - armSwing : -armSwing), anchor: .top)
                        .offset(x: 10.5, y: 2)
                    // Head: skin, hair cap, eyes
                    Circle().fill(skin).frame(width: 16, height: 16).offset(y: -11)
                    Circle().fill(hair).frame(width: 16, height: 16)
                        .mask(Rectangle().frame(width: 16, height: 8).offset(y: -4))
                        .offset(y: -13)
                    Circle().fill(Color.black.opacity(0.75)).frame(width: 2, height: 2)
                        .offset(x: -3.2, y: -10)
                    Circle().fill(Color.black.opacity(0.75)).frame(width: 2, height: 2)
                        .offset(x: 3.2, y: -10)
                    // Status dot
                    Circle().fill(emp.status.color).frame(width: 8, height: 8)
                        .overlay(Circle().stroke(.white, lineWidth: 1.2))
                        .offset(x: 11, y: -17)
                }
                .frame(width: 34, height: 44)
                Text(emp.name)
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(Theme.navy)
                    .lineLimit(1)
                    .padding(.horizontal, 5).padding(.vertical, 1)
                    .background(.white.opacity(0.88), in: Capsule())
                if emp.status == .working {
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.black.opacity(0.25)).frame(width: 32, height: 3.5)
                        Capsule().fill(.green).frame(width: 32 * progress / 100, height: 3.5)
                    }
                } else {
                    Color.clear.frame(height: 3.5)
                }
            }
        }
        .buttonStyle(.plain)
        .position(x: min(max(pos.point.x, 0.045), 0.955) * size.width,
                  y: min(max(pos.point.y, 0.035), 0.965) * size.height - bob)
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
                        .font(.caption).foregroundStyle(.white.opacity(0.9)).lineLimit(2)
                } else {
                    Text("لا نشاط حالياً").font(.caption).foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
            }
            .padding(14).glassCard()
        }
    }

    private var legend: some View {
        HStack(spacing: 14) {
            ForEach(WorkStatus.allCases, id: \.self) { s in
                Label(s.rawValue, systemImage: s.icon).font(.caption)
                    .foregroundStyle(s.color)
            }
        }
        .frame(maxWidth: .infinity).padding(.vertical, 12).glassCard()
    }

    private var employeeStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("الفريق — اضغط على أي موظف").font(.headline).foregroundStyle(Theme.goldLight)
            ForEach(store.effectiveEmployees) { emp in
                Button { selected = emp } label: {
                    HStack(spacing: 12) {
                        Circle().fill(store.dept(emp.departmentID).color)
                            .frame(width: 42, height: 42)
                            .overlay(Text(emp.initials).bold().foregroundStyle(.white))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(emp.name).font(.body.bold()).foregroundStyle(.white)
                            Text("\(emp.role) • \(store.dept(emp.departmentID).name)")
                                .font(.caption).foregroundStyle(.white.opacity(0.65))
                            Text(CompanyData.profile(emp).expertise).font(.caption2).foregroundStyle(Theme.goldLight.opacity(0.9)).lineLimit(1)
                            Text(emp.task).font(.caption2).foregroundStyle(.white.opacity(0.55)).lineLimit(1)
                        }
                        Spacer()
                        Label(emp.status.rawValue, systemImage: emp.status.icon)
                            .font(.caption.bold()).foregroundStyle(emp.status.color)
                    }
                    .padding(14).glassCard()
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
        let profile = CompanyData.profile(emp)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 16) {
                        ZStack {
                            Circle().fill(store.dept(emp.departmentID).color.opacity(0.30)).frame(width: 78, height: 78)
                            Text(emp.initials).font(.largeTitle.bold()).foregroundStyle(.white)
                            Circle().fill(emp.status.color).frame(width: 16, height: 16)
                                .overlay(Circle().stroke(Theme.navy, lineWidth: 2))
                                .offset(x: 28, y: 28)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(emp.name).font(.title.bold()).foregroundStyle(.white)
                            Text(emp.role).font(.subheadline.bold()).foregroundStyle(Theme.goldLight)
                            Text(store.dept(emp.departmentID).name).font(.caption).foregroundStyle(.white.opacity(0.65))
                            Chip(text: emp.status.rawValue, icon: emp.status.icon, color: emp.status.color)
                        }
                        Spacer()
                        TimelineView(.animation(minimumInterval: 0.5, paused: !store.animationsOn)) { timeline in
                            ProgressRing(progress: store.liveProgress(emp, time: timeline.date.timeIntervalSinceReferenceDate),
                                         color: emp.status == .working ? .green : emp.status.color, size: 64)
                        }
                    }
                    .padding(18).glassCard(radius: 28)

                    card("الخبرة ويدير إيش", icon: "star.fill") {
                        flowChips(profile.expertise)
                        row("يدير", profile.ownership)
                        row("مؤشر الأداء", profile.kpi)
                    }
                    card("مسؤولياته", icon: "checkmark.circle.fill") {
                        ForEach(profile.responsibilities, id: \.self) { item in
                            Label(item, systemImage: "checkmark.circle").foregroundStyle(.white.opacity(0.9))
                        }
                    }
                    card("أعماله ومخرجاته", icon: "doc.text.fill") {
                        ForEach(profile.works, id: \.self) { item in
                            Label(item, systemImage: "doc.text.fill").foregroundStyle(.white.opacity(0.9))
                        }
                    }
                    card("يسوي الحين — مباشر", icon: "bolt.fill") {
                        Text(emp.task).foregroundStyle(.white)
                        TimelineView(.animation(minimumInterval: 0.25, paused: !store.animationsOn)) { timeline in
                            let progress = store.liveProgress(emp, time: timeline.date.timeIntervalSinceReferenceDate)
                            VStack(alignment: .leading, spacing: 6) {
                                ProgressView(value: progress, total: 100)
                                    .tint(emp.status == .working ? .green : .orange)
                                Text("التقدم \(Int(progress))٪" + (emp.status == .working ? " ويزيد وهو شغال" : ""))
                                    .font(.caption).foregroundStyle(.white.opacity(0.65))
                            }
                        }
                        row("الخطوة الجاية", emp.nextStep)
                    }
                    let pending = store.ideas.filter { $0.employeeID == emp.id && $0.state == "pending" }
                    if !pending.isEmpty {
                        card("فكرة تنتظر موافقتك", icon: "lightbulb.fill") {
                            ForEach(pending) { idea in
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(idea.title).font(.headline).foregroundStyle(.white)
                                        Spacer()
                                        ProgressRing(progress: Double(idea.score), size: 50)
                                    }
                                    Text(idea.detail).font(.caption).foregroundStyle(.white.opacity(0.75))
                                    HStack(spacing: 12) {
                                        Button("اعتماد ✅") { store.approveIdea(idea) }
                                            .buttonStyle(.borderedProminent).tint(.green)
                                        Button("رفض") { store.rejectIdea(idea) }
                                            .buttonStyle(.bordered).tint(.red)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .premiumBackground()
            .navigationTitle(emp.name)
            .toolbar { Button("تم") { dismiss() } }
        }
        .presentationDetents([.medium, .large])
    }

    private func card<Content: View>(_ title: String, icon: String,
                                     @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon).font(.headline).foregroundStyle(Theme.goldLight)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).glassCard(radius: 28)
    }
    private func row(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption.bold()).foregroundStyle(.white.opacity(0.55))
            Text(value).foregroundStyle(.white.opacity(0.92))
        }
    }
    private func flowChips(_ expertise: String) -> some View {
        let parts = expertise.split(separator: " ").map(String.init)
        return VStack(alignment: .leading, spacing: 6) {
            Text("الخبرة").font(.caption.bold()).foregroundStyle(.white.opacity(0.55))
            Text(expertise).foregroundStyle(.white.opacity(0.92))
            HStack(spacing: 6) {
                ForEach(Array(parts.prefix(3).enumerated()), id: \.offset) { _, part in
                    Chip(text: part, color: .cyan)
                }
            }
        }
    }
}
