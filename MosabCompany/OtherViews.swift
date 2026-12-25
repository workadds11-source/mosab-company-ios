import SwiftUI

struct DepartmentsView: View {
    @EnvironmentObject var store: CompanyStore
    var body: some View {
        NavigationStack {
            List(store.departments) { dept in
                let staff = store.effectiveEmployees.filter { $0.departmentID == dept.id }
                let working = staff.filter { $0.status == .working }.count
                NavigationLink {
                    List {
                        Section("الحالة") {
                            Label(dept.status.rawValue, systemImage: dept.status.icon)
                                .foregroundStyle(dept.status.color).bold()
                            Text(dept.summary)
                            LabeledContent("شغالين الحين", value: "\(working) من \(staff.count)")
                            LabeledContent("مهام نشطة", value: "\(store.activeTaskCount(departmentName: dept.name))")
                        }
                        Section("الخطوة الجاية") { Text(dept.nextStep) }
                        Section("من يدير إيش في القسم") {
                            ForEach(staff) { emp in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(emp.name) — \(emp.role)").bold()
                                    Text(CompanyData.profile(emp).ownership)
                                        .font(.caption).foregroundStyle(.secondary)
                                    Text("الخبرة: \(CompanyData.profile(emp).expertise)")
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                        }
                        Section("الموظفون — مباشر") {
                            ForEach(staff) { emp in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text("\(emp.name) — \(emp.role)").bold()
                                        Spacer()
                                        Label(emp.status.rawValue, systemImage: emp.status.icon)
                                            .font(.caption.bold()).foregroundStyle(emp.status.color)
                                    }
                                    Text(emp.task).font(.caption).foregroundStyle(.secondary)
                                    Text("خبرة: \(CompanyData.profile(emp).expertise) • أعمال: \(CompanyData.profile(emp).works.count) • \(CompanyData.profile(emp).kpi)")
                                        .font(.caption2).foregroundStyle(.secondary)
                                    if emp.status == .working || emp.status == .waiting {
                                        TimelineView(.animation(minimumInterval: 0.5, paused: !store.animationsOn)) { timeline in
                                            let progress = store.liveProgress(emp, time: timeline.date.timeIntervalSinceReferenceDate)
                                            HStack {
                                                ProgressView(value: progress, total: 100)
                                                    .tint(emp.status == .working ? .green : .orange)
                                                Text("\(Int(progress))٪").font(.caption.bold())
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .navigationTitle(dept.name)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: dept.icon).foregroundStyle(dept.color).frame(width: 30)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(dept.name).bold()
                            Text(dept.subtitle).font(.caption).foregroundStyle(.secondary)
                            Text("\(working) شغال • \(store.activeTaskCount(departmentName: dept.name)) مهمة نشطة")
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(dept.status.rawValue).font(.caption.bold())
                            .foregroundStyle(dept.status.color)
                    }
                }
            }
            .navigationTitle("الأقسام")
            .refreshable { await store.syncNow() }
        }
    }
}

struct TasksView: View {
    @EnvironmentObject var store: CompanyStore
    @State private var newTitle = ""
    @State private var department = "Nocturne Drift"
    @State private var approval = false

    var body: some View {
        NavigationStack {
            List {
                Section("💡 أفكار تنتظر موافقتك") {
                    let pending = store.ideas.filter { $0.state == "pending" }
                    if pending.isEmpty {
                        Text("لا أفكار معلقة — كل شيء محسوم.").foregroundStyle(.secondary)
                    }
                    ForEach(pending) { idea in ideaRow(idea) }
                }
                Section("قراراتك السابقة") {
                    ForEach(store.ideas.filter { $0.state != "pending" }) { idea in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(idea.title)
                                Text(idea.department).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if idea.pendingSync == true {
                                Text("بانتظار المزامنة").font(.caption2.bold()).foregroundStyle(.blue)
                            }
                            Text(idea.state == "approved" ? "معتمدة ✅" : "مرفوضة")
                                .font(.caption.bold())
                                .foregroundStyle(idea.state == "approved" ? .green : .red)
                            Button("إرجاع") { store.resetIdea(idea) }
                                .font(.caption)
                        }
                    }
                }
                Section("مهمة جديدة") {
                    TextField("عنوان المهمة", text: $newTitle)
                    Picker("القسم", selection: $department) {
                        ForEach(store.departments) { d in Text(d.name).tag(d.name) }
                    }
                    Toggle("تحتاج موافقة مصعب", isOn: $approval)
                    Button("أضف المهمة") {
                        let t = newTitle.trimmingCharacters(in: .whitespaces)
                        guard !t.isEmpty else { return }
                        store.add(t, department: department, approval: approval)
                        newTitle = ""; approval = false
                    }
                    .disabled(newTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                Section("ينتظر موافقتك") {
                    ForEach(store.tasks.filter { $0.needsApproval && !$0.done }) { task in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(task.title)
                                Text(task.department).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("اعتماد") { store.approveTask(task) }
                                .buttonStyle(.borderedProminent).font(.caption)
                        }
                    }
                }
                Section("كل المهام") {
                    ForEach(store.tasks) { task in row(task) }
                        .onDelete { store.delete(at: $0) }
                }
            }
            .navigationTitle("الأفكار والمهام")
            .refreshable { await store.syncNow() }
        }
    }

    private func ideaRow(_ idea: IdeaItem) -> some View {
        let emp = CompanyData.employees.first { $0.id == idea.employeeID }
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(idea.title).bold()
                Spacer()
                Text("\(idea.score)٪").font(.headline).foregroundStyle(.orange)
            }
            Text(idea.detail).font(.caption).foregroundStyle(.secondary)
            Text("\(idea.department)\(emp.map { " • \($0.name) — \($0.role)" } ?? "")")
                .font(.caption2).foregroundStyle(.secondary)
            Text("نسبة النجاح المتوقعة").font(.caption2).foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button("اعتماد ✅") { store.approveIdea(idea) }
                    .buttonStyle(.borderedProminent)
                Button("رفض") { store.rejectIdea(idea) }
                    .buttonStyle(.bordered).tint(.red)
            }
            Text("الاعتماد يحوّلها لمهمة الموظف الحالية ويبدأ يشتغل عليها مباشرة.")
                .font(.caption2).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    private func row(_ task: TaskItem) -> some View {
        Button { store.toggle(task) } label: {
            HStack {
                Image(systemName: task.done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(task.done ? .green : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title).strikethrough(task.done).foregroundStyle(.primary)
                    Text(task.department).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if task.needsApproval && !task.done {
                    Text("موافقة").font(.caption.bold()).foregroundStyle(.orange)
                }
                if task.pendingSync == true {
                    Text("بانتظار المزامنة").font(.caption2.bold()).foregroundStyle(.blue)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: CompanyStore
    var body: some View {
        NavigationStack {
            Form {
                Section("العرض") {
                    Toggle("حركة الموظفين المباشرة", isOn: $store.animationsOn)
                    Text("الموظفون يكتبون على مكاتبهم، يمشون للكوفي والألعاب والاجتماعات، وتتقدم نسبة مهامهم وهم شغالين.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("المزامنة المباشرة") {
                    HStack(spacing: 6) {
                        Circle().fill(store.isLive ? .green : .orange).frame(width: 9, height: 9)
                        Text(store.isSyncing ? "جارٍ المزامنة…" : store.syncNote).bold()
                            .foregroundStyle(store.isLive ? .green : .orange)
                    }
                    LabeledContent("آخر مزامنة", value: store.lastSyncText)
                    LabeledContent("بانتظار المزامنة", value: "\(store.pendingSyncCount)")
                    Button("مزامنة الحين") { Task { await store.syncNow() } }
                    Text("التطبيق مرتبط مباشرة بالمشاريع: يجلب حالات الأقسام والموظفين والمهام والأفكار عند الفتح وكل 60 ثانية وبسحب الشاشة للتحديث. عند انقطاع النت يعرض آخر بيانات محفوظة ويعلّمها بوضوح. موافقاتك ومهامك داخل التطبيق محفوظة على جهازك وتظهر «بانتظار المزامنة» — لا تُرسل للمشاريع حتى يتوفر مسار إرسال.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("عن التطبيق") {
                    LabeledContent("الاسم", value: "شركة مصعب")
                    LabeledContent("العمل", value: "مباشر ومرتبط بالمشاريع عبر الإنترنت")
                    LabeledContent("البيانات", value: "آخر مزامنة محفوظة للعرض عند انقطاع النت")
                }
            }
            .navigationTitle("الإعدادات")
        }
    }
}
