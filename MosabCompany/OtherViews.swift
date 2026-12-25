import SwiftUI

// MARK: - Premium departments + org chart

struct DepartmentsView: View {
    @EnvironmentObject var store: CompanyStore
    @State private var showOrg = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    Button { showOrg = true } label: {
                        HStack {
                            Image(systemName: "person.3.sequence.fill").foregroundStyle(Theme.gold)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("الهيكل التنظيمي").font(.headline).foregroundStyle(.white)
                                Text("مصعب ← مديرو الأقسام ← الموظفون").font(.caption).foregroundStyle(.white.opacity(0.65))
                            }
                            Spacer()
                            Image(systemName: "chevron.left").foregroundStyle(.white.opacity(0.5))
                        }
                        .padding(16).glassCard()
                    }
                    .buttonStyle(.plain)
                    ForEach(store.departments) { dept in
                        NavigationLink { DepartmentDetail(dept: dept) } label: { deptCard(dept) }
                            .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .premiumBackground()
            .navigationTitle("الأقسام")
            .refreshable { await store.syncNow() }
            .sheet(isPresented: $showOrg) { OrgChartView() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("إدارات الشركة").font(.title.bold()).foregroundStyle(.white)
                Spacer()
                Chip(text: store.isLive ? "مباشر" : "محفوظ", icon: "dot.radiowaves.left.and.right",
                     color: store.isLive ? .green : .orange)
            }
            Text("كل قسم بمديره وموظفيه وخبراتهم ومهامهم الحالية.")
                .font(.subheadline).foregroundStyle(.white.opacity(0.7))
            Text(store.lastSyncText).font(.caption).foregroundStyle(Theme.goldLight)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18).glassCard(radius: 28)
    }

    private func deptCard(_ dept: Department) -> some View {
        let staff = store.effectiveEmployees.filter { $0.departmentID == dept.id }
        let working = staff.filter { $0.status == .working }.count
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(dept.color.opacity(0.22)).frame(width: 52, height: 52)
                    Image(systemName: dept.icon).font(.title3.bold()).foregroundStyle(dept.color)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(dept.name).font(.headline).foregroundStyle(.white)
                    Text(dept.subtitle).font(.caption).foregroundStyle(.white.opacity(0.65))
                }
                Spacer()
                Chip(text: dept.status.rawValue, icon: dept.status.icon, color: dept.status.color)
            }
            Text(dept.summary).font(.caption).foregroundStyle(.white.opacity(0.75)).lineLimit(3)
            HStack(spacing: 8) {
                Chip(text: "\(working) شغال", icon: "bolt.fill", color: .green)
                Chip(text: "\(staff.count) موظف", icon: "person.2.fill", color: .cyan)
                Chip(text: "\(store.activeTaskCount(departmentName: dept.name)) مهمة", icon: "checklist", color: Theme.gold)
            }
            if !staff.isEmpty {
                HStack(spacing: -8) {
                    ForEach(staff) { emp in
                        Circle().fill(dept.color).frame(width: 30, height: 30)
                            .overlay(Text(emp.initials).font(.caption.bold()).foregroundStyle(.white))
                            .overlay(Circle().stroke(Theme.navy, lineWidth: 2))
                    }
                    Spacer()
                    Text("مدير القسم: \(manager(of: dept)?.name ?? "مصعب")")
                        .font(.caption.bold()).foregroundStyle(Theme.goldLight)
                }
            }
        }
        .padding(16).glassCard(radius: 28)
    }

    func manager(of dept: Department) -> Employee? {
        store.effectiveEmployees.first { $0.departmentID == dept.id }
    }
}

struct DepartmentDetail: View {
    let dept: Department
    @EnvironmentObject var store: CompanyStore
    @State private var selected: Employee?
    var body: some View {
        let staff = store.effectiveEmployees.filter { $0.departmentID == dept.id }
        let working = staff.filter { $0.status == .working }.count
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: dept.icon).font(.title.bold()).foregroundStyle(dept.color)
                        VStack(alignment: .leading) {
                            Text(dept.name).font(.title2.bold()).foregroundStyle(.white)
                            Text(dept.subtitle).font(.caption).foregroundStyle(.white.opacity(0.65))
                        }
                        Spacer()
                        Chip(text: dept.status.rawValue, icon: dept.status.icon, color: dept.status.color)
                    }
                    Text(dept.summary).foregroundStyle(.white.opacity(0.85))
                    Divider().background(Color.white.opacity(0.15))
                    Label("الخطوة الجاية: \(dept.nextStep)", systemImage: "arrow.forward.circle.fill")
                        .font(.subheadline.bold()).foregroundStyle(Theme.goldLight)
                    HStack(spacing: 8) {
                        Chip(text: "\(working) من \(staff.count) شغالين", icon: "bolt.fill", color: .green)
                        Chip(text: "\(store.activeTaskCount(departmentName: dept.name)) مهمة نشطة", icon: "checklist")
                    }
                }
                .padding(18).glassCard(radius: 28)

                if let mgr = staff.first {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("مدير القسم").font(.headline).foregroundStyle(Theme.goldLight)
                        employeeRow(mgr, isManager: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("الموظفون — خبرات ومهام مباشرة").font(.headline).foregroundStyle(.white)
                    ForEach(staff) { emp in employeeRow(emp, isManager: false) }
                    if staff.isEmpty {
                        Text("لا موظفون في هذا القسم — استراحة الفريق.")
                            .foregroundStyle(.white.opacity(0.65)).padding(16).glassCard()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding()
        }
        .premiumBackground()
        .navigationTitle(dept.name)
        .sheet(item: $selected) { emp in EmployeeDetail(employee: emp) }
    }

    private func employeeRow(_ emp: Employee, isManager: Bool) -> some View {
        Button { selected = emp } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(dept.color.opacity(0.25)).frame(width: 50, height: 50)
                    Text(emp.initials).font(.headline.bold()).foregroundStyle(.white)
                    Circle().fill(emp.status.color).frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Theme.navy, lineWidth: 2))
                        .offset(x: 18, y: 18)
                }
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(emp.name).font(.headline).foregroundStyle(.white)
                        if isManager { Chip(text: "مدير", icon: "crown.fill") }
                    }
                    Text(emp.role).font(.caption.bold()).foregroundStyle(Theme.goldLight)
                    Text(CompanyData.profile(emp).expertise).font(.caption)
                        .foregroundStyle(.white.opacity(0.7)).lineLimit(2)
                    Text(emp.task).font(.caption2).foregroundStyle(.white.opacity(0.55)).lineLimit(2)
                }
                Spacer()
                TimelineView(.animation(minimumInterval: 0.5, paused: !store.animationsOn)) { timeline in
                    ProgressRing(progress: store.liveProgress(emp, time: timeline.date.timeIntervalSinceReferenceDate),
                                 color: emp.status == .working ? .green : emp.status.color)
                }
            }
            .padding(14).glassCard()
        }
        .buttonStyle(.plain)
    }
}

struct OrgChartView: View {
    @EnvironmentObject var store: CompanyStore
    @Environment(\.dismiss) var dismiss
    @State private var selected: Employee?
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 6) {
                        ZStack {
                            Circle().fill(Theme.gold).frame(width: 68, height: 68)
                            Image(systemName: "crown.fill").font(.title).foregroundStyle(Theme.navy)
                        }
                        Text("مصعب").font(.title2.bold()).foregroundStyle(.white)
                        Text("المدير العام — القرارات والموافقات").font(.caption).foregroundStyle(Theme.goldLight)
                    }
                    .padding(18).frame(maxWidth: .infinity).glassCard(radius: 28)
                    Image(systemName: "arrow.down").foregroundStyle(Theme.gold)
                    ForEach(store.departments.filter { $0.id != "coffee" }) { dept in
                        let staff = store.effectiveEmployees.filter { $0.departmentID == dept.id }
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: dept.icon).foregroundStyle(dept.color)
                                Text(dept.name).font(.headline).foregroundStyle(.white)
                                Spacer()
                                Chip(text: dept.status.rawValue, color: dept.status.color)
                            }
                            ForEach(Array(staff.enumerated()), id: \.element.id) { idx, emp in
                                Button { selected = emp } label: {
                                    HStack(spacing: 10) {
                                        Text(idx == 0 ? "👑" : "•").frame(width: 24)
                                        Circle().fill(dept.color).frame(width: 34, height: 34)
                                            .overlay(Text(emp.initials).font(.caption.bold()).foregroundStyle(.white))
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text("\(emp.name) — \(emp.role)").font(.subheadline.bold()).foregroundStyle(.white)
                                            Text(CompanyData.profile(emp).ownership).font(.caption2)
                                                .foregroundStyle(.white.opacity(0.65)).lineLimit(2)
                                        }
                                        Spacer()
                                        Circle().fill(emp.status.color).frame(width: 9, height: 9)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(16).glassCard(radius: 28)
                    }
                }
                .padding()
            }
            .premiumBackground()
            .navigationTitle("الهيكل التنظيمي")
            .toolbar { Button("تم") { dismiss() } }
            .sheet(item: $selected) { emp in EmployeeDetail(employee: emp) }
        }
    }
}

// MARK: - Tasks & ideas (premium)

struct TasksView: View {
    @EnvironmentObject var store: CompanyStore
    @State private var newTitle = ""
    @State private var department = "Nocturne Drift"
    @State private var approval = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    sectionTitle("💡 أفكار تنتظر موافقتك")
                    let pending = store.ideas.filter { $0.state == "pending" }
                    if pending.isEmpty { emptyCard("لا أفكار معلقة — كل شيء محسوم.") }
                    ForEach(pending) { idea in ideaCard(idea) }

                    sectionTitle("قراراتك السابقة")
                    ForEach(store.ideas.filter { $0.state != "pending" }) { idea in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(idea.title).foregroundStyle(.white)
                                Text(idea.department).font(.caption).foregroundStyle(.white.opacity(0.6))
                            }
                            Spacer()
                            if idea.pendingSync == true { Chip(text: "بانتظار المزامنة", color: .cyan) }
                            Chip(text: idea.state == "approved" ? "معتمدة ✅" : "مرفوضة",
                                 color: idea.state == "approved" ? .green : .red)
                            Button("إرجاع") { store.resetIdea(idea) }.font(.caption.bold())
                        }
                        .padding(14).glassCard()
                    }

                    sectionTitle("مهمة جديدة")
                    VStack(spacing: 12) {
                        TextField("عنوان المهمة", text: $newTitle)
                            .textFieldStyle(.roundedBorder)
                        Picker("القسم", selection: $department) {
                            ForEach(store.departments) { d in Text(d.name).tag(d.name) }
                        }
                        .pickerStyle(.menu).tint(Theme.gold)
                        Toggle("تحتاج موافقة مصعب", isOn: $approval).foregroundStyle(.white)
                        Button("أضف المهمة") {
                            let t = newTitle.trimmingCharacters(in: .whitespaces)
                            guard !t.isEmpty else { return }
                            store.add(t, department: department, approval: approval)
                            newTitle = ""; approval = false
                        }
                        .buttonStyle(.borderedProminent).tint(Theme.gold)
                        .disabled(newTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    .padding(16).glassCard(radius: 28)

                    sectionTitle("ينتظر موافقتك")
                    ForEach(store.tasks.filter { $0.needsApproval && !$0.done }) { task in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(task.title).foregroundStyle(.white)
                                Text(task.department).font(.caption).foregroundStyle(.white.opacity(0.6))
                            }
                            Spacer()
                            Button("اعتماد") { store.approveTask(task) }
                                .buttonStyle(.borderedProminent).tint(Theme.gold).font(.caption.bold())
                        }
                        .padding(14).glassCard()
                    }

                    sectionTitle("كل المهام")
                    ForEach(store.tasks) { task in taskRow(task) }
                }
                .padding()
            }
            .premiumBackground()
            .navigationTitle("الأفكار والمهام")
            .refreshable { await store.syncNow() }
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text).font(.headline).foregroundStyle(Theme.goldLight)
    }
    private func emptyCard(_ text: String) -> some View {
        Text(text).foregroundStyle(.white.opacity(0.65)).padding(16).frame(maxWidth: .infinity, alignment: .leading).glassCard()
    }

    private func ideaCard(_ idea: IdeaItem) -> some View {
        let emp = CompanyData.employees.first { $0.id == idea.employeeID }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(idea.title).font(.headline).foregroundStyle(.white)
                Spacer()
                ProgressRing(progress: Double(idea.score), color: Theme.gold, size: 52)
            }
            Text(idea.detail).font(.caption).foregroundStyle(.white.opacity(0.75))
            HStack(spacing: 6) {
                Chip(text: idea.department, icon: "building.2.fill", color: .cyan)
                if let emp { Chip(text: "\(emp.name) — \(emp.role)", icon: "person.fill") }
            }
            Text("نسبة النجاح المتوقعة").font(.caption2).foregroundStyle(.white.opacity(0.55))
            HStack(spacing: 12) {
                Button("اعتماد ✅") { store.approveIdea(idea) }
                    .buttonStyle(.borderedProminent).tint(.green)
                Button("رفض") { store.rejectIdea(idea) }
                    .buttonStyle(.bordered).tint(.red)
            }
            Text("الاعتماد يحوّلها لمهمة الموظف الحالية ويبدأ يشتغل عليها مباشرة.")
                .font(.caption2).foregroundStyle(.white.opacity(0.55))
        }
        .padding(16).glassCard(radius: 28)
    }

    private func taskRow(_ task: TaskItem) -> some View {
        Button { store.toggle(task) } label: {
            HStack(spacing: 10) {
                Image(systemName: task.done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(task.done ? .green : .white.opacity(0.5))
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title).strikethrough(task.done).foregroundStyle(.white)
                    Text(task.department).font(.caption).foregroundStyle(.white.opacity(0.6))
                }
                Spacer()
                if task.needsApproval && !task.done { Chip(text: "موافقة", color: .orange) }
                if task.pendingSync == true { Chip(text: "بانتظار المزامنة", color: .cyan) }
            }
            .padding(14).glassCard()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Settings (premium)

struct SettingsView: View {
    @EnvironmentObject var store: CompanyStore
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("العرض").font(.headline).foregroundStyle(Theme.goldLight)
                        Toggle("حركة الموظفين المباشرة", isOn: $store.animationsOn).foregroundStyle(.white)
                        Text("الموظفون يكتبون على مكاتبهم، يمشون للكوفي والألعاب والاجتماعات، وتتقدم نسبة مهامهم وهم شغالين.")
                            .font(.caption).foregroundStyle(.white.opacity(0.65))
                    }
                    .padding(16).glassCard(radius: 28)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("المزامنة المباشرة").font(.headline).foregroundStyle(Theme.goldLight)
                        HStack(spacing: 6) {
                            Circle().fill(store.isLive ? .green : .orange).frame(width: 9, height: 9)
                            Text(store.isSyncing ? "جارٍ المزامنة…" : store.syncNote).bold()
                                .foregroundStyle(store.isLive ? .green : .orange)
                        }
                        Text(store.lastSyncText).foregroundStyle(.white.opacity(0.8))
                        Text("بانتظار المزامنة: \(store.pendingSyncCount)").foregroundStyle(.white.opacity(0.8))
                        Button("مزامنة الحين") { Task { await store.syncNow() } }
                            .buttonStyle(.borderedProminent).tint(Theme.gold)
                        Text("التطبيق مرتبط مباشرة بالمشاريع: يجلب حالات الأقسام والموظفين والمهام والأفكار عند الفتح وكل 60 ثانية وبسحب الشاشة للتحديث. عند انقطاع النت يعرض آخر بيانات محفوظة ويعلّمها بوضوح. موافقاتك ومهامك داخل التطبيق محفوظة على جهازك وتظهر «بانتظار المزامنة» — لا تُرسل للمشاريع حتى يتوفر مسار إرسال.")
                            .font(.caption).foregroundStyle(.white.opacity(0.65))
                    }
                    .padding(16).glassCard(radius: 28)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("عن التطبيق").font(.headline).foregroundStyle(Theme.goldLight)
                        Text("شركة مصعب — مباشر ومرتبط بالمشاريع عبر الإنترنت")
                            .foregroundStyle(.white.opacity(0.85))
                        Text("آخر مزامنة محفوظة للعرض عند انقطاع النت")
                            .font(.caption).foregroundStyle(.white.opacity(0.65))
                    }
                    .padding(16).glassCard(radius: 28)
                }
                .padding()
            }
            .premiumBackground()
            .navigationTitle("الإعدادات")
        }
    }
}
