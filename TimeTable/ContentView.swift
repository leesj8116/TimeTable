import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var allAppointments: [Appointment]
    @Query private var allDogs: [Dog]

    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: AppTab = .timetable
    // 시간표 탭이 가려져 있어도 주를 되돌릴 수 있도록 여기서 들고 있는다
    @State private var timetableViewModel = TimetableViewModel()

    enum AppTab: Hashable {
        case timetable, members, waiting
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("시간표", systemImage: "calendar", value: .timetable) {
                WeeklyTimetableView(viewModel: timetableViewModel)
            }

            Tab("회원", systemImage: "pawprint", value: .members) {
                DogListView()
            }

            Tab("대기", systemImage: "clock.badge.questionmark", value: .waiting) {
                WaitingMemoView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .onChange(of: router.pendingAction, initial: true) {
            // 액션 버튼·단축어 요청은 모두 시간표 탭에서 처리한다
            if router.pendingAction != nil {
                selectedTab = .timetable
            }
        }
        .onChange(of: scenePhase) { oldPhase, newPhase in
            // 앱을 나갔다 돌아오면 항상 이번 주를 보여준다.
            // 나갈 때 미리 되돌려 이전 주가 비치지 않게 하고, 그사이 날짜가 바뀔 수 있어 돌아올 때 다시 맞춘다
            if oldPhase == .background || newPhase == .background {
                timetableViewModel.goToCurrentWeek()
            }
        }
        .onAppear {
            #if DEBUG
            ScreenshotSeedData.seedIfNeeded(modelContext: modelContext)
            #endif
            DogMigrationHelper.migrateToPhoneCodeKeys(
                for: allDogs,
                appointments: allAppointments,
                modelContext: modelContext
            )
            DogMigrationHelper.backfillDogs(
                for: allAppointments,
                existingDogs: allDogs,
                modelContext: modelContext
            )
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Appointment.self, Dog.self], inMemory: true)
        .environment(HolidayStore())
        .environment(AppRouter.shared)
}
