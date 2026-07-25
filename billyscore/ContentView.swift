//
//  ContentView.swift
//  billyscore
//
//  Created by Spencer on 7/6/26.
//

import SwiftUI
import UIKit

enum GameType: String, CaseIterable, Identifiable {
    case fourBall = "4구"
    case threeCushion = "3구"

    var id: String { rawValue }

    var description: String {
        switch self {
        case .fourBall:
            return "2인 4구 경기 점수판"
        case .threeCushion:
            return "2인 3쿠션 경기 점수판"
        }
    }
}

enum AppTab: Hashable {
    case main
    case records
    case settings
}

enum MatchMode: String, CaseIterable, Identifiable {
    case individual = "개인전"
    case team = "팀전"

    var id: String { rawValue }
}

struct PlayerSetup: Identifiable {
    let id = UUID()
    var name: String
    var targetScore: Int
}

struct ContentView: View {
    @State private var isSplashFinished = false

    var body: some View {
        Group {
            if isSplashFinished {
                RootTabView()
            } else {
                SplashView(isFinished: $isSplashFinished)
            }
        }
    }
}

struct SplashView: View {
    @Binding var isFinished: Bool

    var body: some View {
        VStack(spacing: 12) {
            Text("BillyScore")
                .font(.system(size: 42, weight: .bold, design: .rounded))

            Text("2026 Copyright to Spencer")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                isFinished = true
            }
        }
    }
}

struct RootTabView: View {
    @State private var selectedTab: AppTab = .main

    var body: some View {
        TabView(selection: $selectedTab) {
            MainView()
                .tabItem {
                    Label("메인", systemImage: "house")
                }
                .tag(AppTab.main)

            NavigationStack {
                RecordsView()
            }
            .tabItem {
                Label("기록", systemImage: "clock.arrow.circlepath")
            }
            .tag(AppTab.records)

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("설정", systemImage: "gearshape")
            }
            .tag(AppTab.settings)
        }
    }
}

struct MainView: View {
    @AppStorage("primaryPlayerName") private var primaryPlayerName = "Spencer"
    @AppStorage("fourBallTargetScore") private var fourBallTargetScoreText = ""
    @AppStorage("threeCushionTargetScore") private var threeCushionTargetScoreText = ""
    @AppStorage("hasCompletedInitialSetup") private var hasCompletedInitialSetup = false

    @State private var navigationPath: [GameType] = []
    @State private var blockedGameAlertMessage = ""
    @State private var isBlockedGameAlertPresented = false
    @State private var isSetupSheetPresented = false

    var body: some View {
        NavigationStack(path: $navigationPath) {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("BillyScore")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("실시간 점수판으로 경기 흐름을 관리해보세요.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 12) {
                    ForEach(GameType.allCases) { gameType in
                        Button {
                            startGame(for: gameType)
                        } label: {
                            HStack {
                                Text("\(gameType.rawValue) 시작")
                                    .font(.headline)

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: GameType.self) { gameType in
                GameSetupView(
                    gameType: gameType,
                    defaultPlayerName: primaryPlayerName,
                    defaultTargetScore: configuredTargetScore(for: gameType) ?? 10
                )
            }
            .alert("게임을 시작할 수 없습니다", isPresented: $isBlockedGameAlertPresented) {
                Button("확인") {
                    navigationPath = []
                }
            } message: {
                Text(blockedGameAlertMessage)
            }
            .sheet(isPresented: $isSetupSheetPresented) {
                UserSetupSheet(
                    isFirstVisit: !hasCompletedInitialSetup,
                    onComplete: {
                        hasCompletedInitialSetup = true
                        isSetupSheetPresented = false
                    }
                )
                .interactiveDismissDisabled(!hasCompletedInitialSetup)
            }
            .onAppear {
                if !hasCompletedInitialSetup {
                    isSetupSheetPresented = true
                }
            }
        }
    }

    private func configuredTargetScore(for gameType: GameType) -> Int? {
        let rawValue = gameType == .fourBall ? fourBallTargetScoreText : threeCushionTargetScoreText
        guard let value = Int(rawValue), value > 0 else { return nil }
        return value
    }

    private func startGame(for gameType: GameType) {
        guard configuredTargetScore(for: gameType) != nil else {
            blockedGameAlertMessage = "\(gameType.rawValue) 점수를 설정하세요."
            navigationPath = []
            isBlockedGameAlertPresented = true
            return
        }

        navigationPath.append(gameType)
    }
}

struct GameSetupView: View {
    let gameType: GameType
    let defaultPlayerName: String
    let defaultTargetScore: Int

    @State private var matchMode: MatchMode = .individual
    @State private var individualPlayers: [PlayerSetup]
    @State private var team1Players: [String] = ["Player 1"]
    @State private var team2Players: [String] = ["Player 2"]
    @State private var team1TargetScore: Int
    @State private var team2TargetScore: Int
    @State private var shouldStartGame = false

    init(gameType: GameType, defaultPlayerName: String, defaultTargetScore: Int) {
        self.gameType = gameType
        self.defaultPlayerName = defaultPlayerName
        self.defaultTargetScore = defaultTargetScore
        _individualPlayers = State(initialValue: [
            PlayerSetup(name: defaultPlayerName, targetScore: defaultTargetScore),
            PlayerSetup(name: "Player 2", targetScore: defaultTargetScore)
        ])
        _team1TargetScore = State(initialValue: defaultTargetScore)
        _team2TargetScore = State(initialValue: defaultTargetScore)
    }

    var body: some View {
        Form {
            Section("경기") {
                LabeledContent("종목", value: gameType.rawValue)

                if gameType == .fourBall {
                    Picker("경기 방식", selection: $matchMode) {
                        ForEach(MatchMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }

            if matchMode == .individual || gameType == .threeCushion {
                individualSetupSection
            } else {
                teamSetupSection
            }

            Section {
                NavigationLink(isActive: $shouldStartGame) {
                    ScoreView(
                        gameType: gameType,
                        initialPlayers: scorePlayers
                    )
                } label: {
                    Button("경기 시작") {
                        shouldStartGame = true
                    }
                }
            }
        }
        .navigationTitle("경기 설정")
    }

    private var individualSetupSection: some View {
        Section("플레이어") {
            ForEach(Array(individualPlayers.enumerated()), id: \.element.id) { index, player in
                HStack(spacing: 12) {
                    Image(systemName: "line.3.horizontal")
                        .foregroundStyle(.secondary)

                    TextField(
                        "이름",
                        text: Binding(
                            get: { individualPlayers[index].name },
                            set: { individualPlayers[index].name = $0 }
                        )
                    )

                    TextField(
                        "점수",
                        text: targetScoreBinding(for: index)
                    )
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 72)

                    Button(role: .destructive) {
                        removeIndividualPlayer(at: index)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.plain)
                    .disabled(individualPlayers.count <= 1)
                }
            }
            .onMove(perform: moveIndividualPlayers)

            Button {
                guard individualPlayers.count < 4 else { return }
                individualPlayers.append(
                    PlayerSetup(name: "Player \(individualPlayers.count + 1)", targetScore: defaultTargetScore)
                )
            } label: {
                Label("플레이어 추가", systemImage: "plus")
            }
            .disabled(individualPlayers.count >= 4)
        }
    }

    private var teamSetupSection: some View {
        Group {
            Section("Team 1") {
                ForEach(team1Players.indices, id: \.self) { index in
                    TextField("플레이어 \(index + 1)", text: bindingForTeamPlayer(team: 1, index: index))
                }

                Button {
                    guard team1Players.count < 2 else { return }
                    team1Players.append("Player \(team1Players.count + 1)")
                } label: {
                    Label("Team 1 플레이어 추가", systemImage: "plus")
                }
                .disabled(team1Players.count >= 2)

                if team1Players.count > 1 {
                    Button("마지막 플레이어 삭제", role: .destructive) {
                        team1Players.removeLast()
                    }
                }

                Stepper("팀 목표 점수: \(team1TargetScore)", value: $team1TargetScore, in: 1...999)
            }

            Section("Team 2") {
                ForEach(team2Players.indices, id: \.self) { index in
                    TextField("플레이어 \(index + 1)", text: bindingForTeamPlayer(team: 2, index: index))
                }

                Button {
                    guard team2Players.count < 2 else { return }
                    team2Players.append("Player \(team2Players.count + 2)")
                } label: {
                    Label("Team 2 플레이어 추가", systemImage: "plus")
                }
                .disabled(team2Players.count >= 2)

                if team2Players.count > 1 {
                    Button("마지막 플레이어 삭제", role: .destructive) {
                        team2Players.removeLast()
                    }
                }

                Stepper("팀 목표 점수: \(team2TargetScore)", value: $team2TargetScore, in: 1...999)
            }
        }
    }

    private var scorePlayers: [ScorePlayer] {
        if matchMode == .team && gameType == .fourBall {
            return [
                ScorePlayer(name: "Team 1", targetScore: team1TargetScore, members: sanitizedTeamPlayers(team1Players, fallbackPrefix: "Team 1 Player")),
                ScorePlayer(name: "Team 2", targetScore: team2TargetScore, members: sanitizedTeamPlayers(team2Players, fallbackPrefix: "Team 2 Player"))
            ]
        }

        return individualPlayers.enumerated().map { index, player in
            ScorePlayer(
                name: player.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Player \(index + 1)" : player.name,
                targetScore: player.targetScore
            )
        }
    }

    private func bindingForTeamPlayer(team: Int, index: Int) -> Binding<String> {
        Binding(
            get: {
                team == 1 ? team1Players[index] : team2Players[index]
            },
            set: { newValue in
                if team == 1 {
                    team1Players[index] = newValue
                } else {
                    team2Players[index] = newValue
                }
            }
        )
    }

    private func sanitizedTeamPlayers(_ players: [String], fallbackPrefix: String) -> [String] {
        players.enumerated().map { index, name in
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmedName.isEmpty ? "\(fallbackPrefix) \(index + 1)" : trimmedName
        }
    }

    private func targetScoreBinding(for index: Int) -> Binding<String> {
        Binding(
            get: { String(individualPlayers[index].targetScore) },
            set: { newValue in
                let filtered = newValue.filter(\.isNumber)
                if let value = Int(filtered), value > 0 {
                    individualPlayers[index].targetScore = value
                } else if filtered.isEmpty {
                    individualPlayers[index].targetScore = defaultTargetScore
                }
            }
        )
    }

    private func moveIndividualPlayers(from source: IndexSet, to destination: Int) {
        individualPlayers.move(fromOffsets: source, toOffset: destination)
    }

    private func removeIndividualPlayer(at index: Int) {
        guard individualPlayers.indices.contains(index), individualPlayers.count > 1 else { return }
        individualPlayers.remove(at: index)
    }
}

struct ScoreView: View {
    let gameType: GameType

    @Environment(\.dismiss) private var dismiss
    @State private var players: [ScorePlayer]
    @State private var currentPlayerIndex = 0
    @State private var inning = 1
    @State private var elapsedSeconds = 0
    @State private var isGameStarted = false
    @State private var isPaused = false
    @State private var turnHistory: [TurnSnapshot] = []

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(gameType: GameType, initialPlayers: [ScorePlayer]) {
        self.gameType = gameType
        _players = State(initialValue: initialPlayers)
    }

    var body: some View {
        GeometryReader { proxy in
            let isPortrait = proxy.size.height > proxy.size.width
            let landscapeSize = isPortrait
                ? CGSize(width: proxy.size.height, height: proxy.size.width)
                : proxy.size

            landscapeScoreboard(width: landscapeSize.width, height: landscapeSize.height)
                .frame(width: landscapeSize.width, height: landscapeSize.height)
                .rotationEffect(.degrees(isPortrait ? 90 : 0))
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                .background(Color(.systemBackground))
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            resetMatchStateOnFirstDisplay()
            lockToLandscapeOrientation()
        }
        .onReceive(timer) { _ in
            guard isGameStarted, !isPaused else { return }
            elapsedSeconds += 1
        }
    }

    private func landscapeScoreboard(width: CGFloat, height: CGFloat) -> some View {
        VStack(spacing: 10) {
            scoreTopBar
            scoreboardHeader

            HStack(alignment: .top, spacing: 12) {
                ForEach(players.indices, id: \.self) { index in
                    playerBoard(for: index, availableWidth: width)
                }
            }

            matchControlPanel
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(width: width, height: height, alignment: .top)
    }

    private var scoreTopBar: some View {
        HStack {
            Button {
                restorePortraitOrientation()
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title3)
                    .frame(width: 44, height: 44)
            }

            Spacer()

            Text("점수판")
                .font(.headline)
                .fontWeight(.bold)

            Spacer()

            Button("게임 종료") {
                restorePortraitOrientation()
                dismiss()
            }
            .buttonStyle(.bordered)
        }
        .frame(height: 44)
    }

    private var scoreboardHeader: some View {
        VStack(spacing: 10) {
            HStack {
                headerMetric(title: "종목", value: gameType.rawValue)
                headerMetric(title: "이닝", value: "\(inning)")
                headerMetric(title: "시간", value: formattedElapsedTime)
            }

            HStack(spacing: 8) {
                Image(systemName: statusIconName)
                Text(statusText)
            }
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundStyle(statusColor)
        }
    }

    private var matchControlPanel: some View {
        HStack(spacing: 10) {
            Button {
                if !isGameStarted {
                    isGameStarted = true
                    isPaused = false
                } else {
                    isPaused.toggle()
                }
            } label: {
                Label(primaryControlTitle, systemImage: primaryControlIconName)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

            Button {
                undoTurn()
            } label: {
                Label("턴 취소", systemImage: "arrow.uturn.backward")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(turnHistory.isEmpty || isPaused)
        }
    }

    private func playerBoard(for index: Int, availableWidth: CGFloat) -> some View {
        let player = players[index]
        let isCurrent = index == currentPlayerIndex

        return HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 8) {
                    if player.members.isEmpty {
                        TextField("이름", text: bindingForPlayerName(at: index))
                            .font(.headline)
                    } else {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(player.name)
                                .font(.headline)

                            Text(player.members.joined(separator: " / "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }

                    Spacer(minLength: 0)

                    if isCurrent {
                        Text("현재 차례")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(.blue)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    playerMetric(title: "남은 점수", value: "\(max(0, player.targetScore - player.score))", frameAlignment: .leading)
                    playerMetric(title: "하이런", value: "\(player.highRun)", frameAlignment: .leading)
                    playerMetric(title: "AVG", value: player.averageText(inning: inning), frameAlignment: .leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text("\(player.score)")
                .font(.system(size: 86, weight: .black, design: .rounded))
                .monospacedDigit()
                .frame(minWidth: 120, maxWidth: .infinity)

            VStack(spacing: 10) {
                scoreButton(title: "+1", systemImage: "plus", role: .primary) {
                    setCurrentPlayer(index)
                    addScore(1)
                }

                scoreButton(title: "+5", systemImage: "plus.forwardslash.minus", role: .primary) {
                    setCurrentPlayer(index)
                    addScore(5)
                }

                scoreButton(title: "-1", systemImage: "minus", role: .secondary) {
                    setCurrentPlayer(index)
                    addScore(-1)
                }

                Button {
                    setCurrentPlayer(index)
                    nextTurn()
                } label: {
                    Label("턴 넘김", systemImage: "arrow.turn.down.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(!isGameStarted || isPaused)
            }
        }
        .padding()
        .frame(width: boardWidth(for: availableWidth), alignment: .top)
        .background(Color(.secondarySystemBackground))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .stroke(isCurrent ? Color.blue : Color.clear, lineWidth: 3)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private func boardWidth(for availableWidth: CGFloat) -> CGFloat {
        let horizontalPadding: CGFloat = 32
        let spacing: CGFloat = 12 * CGFloat(max(players.count - 1, 0))
        let usableWidth = max(availableWidth - horizontalPadding - spacing, 720)
        return usableWidth / CGFloat(max(players.count, 1))
    }

    private func playerMetric(title: String, value: String, frameAlignment: Alignment = .center) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.caption)
                .fontWeight(.bold)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: frameAlignment)
    }

    private func headerMetric(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.headline)
                .fontWeight(.bold)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func scoreButton(
        title: String,
        systemImage: String,
        role: ScoreButtonRole,
        action: @escaping () -> Void
    ) -> some View {
        let label = Label(title, systemImage: systemImage)
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)

        return Group {
            if role == .primary {
                Button(action: action) {
                    label
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button(action: action) {
                    label
                }
                .buttonStyle(.bordered)
            }
        }
        .disabled(!isGameStarted || isPaused)
    }

    private func addScore(_ amount: Int) {
        players[currentPlayerIndex].score = max(0, players[currentPlayerIndex].score + amount)
        players[currentPlayerIndex].currentRun = max(0, players[currentPlayerIndex].currentRun + amount)
        players[currentPlayerIndex].highRun = max(
            players[currentPlayerIndex].highRun,
            players[currentPlayerIndex].currentRun
        )
    }

    private func setCurrentPlayer(_ index: Int) {
        guard currentPlayerIndex != index else { return }
        currentPlayerIndex = index
    }

    private func nextTurn() {
        turnHistory.append(
            TurnSnapshot(
                players: players,
                currentPlayerIndex: currentPlayerIndex,
                inning: inning
            )
        )

        players[currentPlayerIndex].currentRun = 0
        currentPlayerIndex = (currentPlayerIndex + 1) % players.count

        if currentPlayerIndex == 0 {
            inning += 1
        }
    }

    private func undoTurn() {
        guard let previousTurn = turnHistory.popLast() else { return }
        players = previousTurn.players
        currentPlayerIndex = previousTurn.currentPlayerIndex
        inning = previousTurn.inning
    }

    private func bindingForPlayerName(at index: Int) -> Binding<String> {
        Binding(
            get: { players[index].name },
            set: { players[index].name = $0 }
        )
    }

    private var formattedElapsedTime: String {
        let minutes = elapsedSeconds / 60
        let seconds = elapsedSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private var statusIconName: String {
        if !isGameStarted { return "stop.circle.fill" }
        return isPaused ? "pause.circle.fill" : "play.circle.fill"
    }

    private var statusText: String {
        if !isGameStarted { return "경기 시작 전" }
        return isPaused ? "일시정지 중" : "경기 진행 중"
    }

    private var statusColor: Color {
        if !isGameStarted { return .secondary }
        return isPaused ? .orange : .green
    }

    private var primaryControlTitle: String {
        if !isGameStarted { return "경기 시작" }
        return isPaused ? "재시작" : "일시정지"
    }

    private var primaryControlIconName: String {
        if !isGameStarted { return "play.fill" }
        return isPaused ? "play.fill" : "pause.fill"
    }

    private func resetMatchStateOnFirstDisplay() {
        guard elapsedSeconds == 0, turnHistory.isEmpty else { return }
        guard players.allSatisfy({ $0.score == 0 && $0.currentRun == 0 && $0.highRun == 0 }) else { return }
        isGameStarted = false
        isPaused = false
    }

    private func lockToLandscapeOrientation() {
        updateOrientation(mask: .landscapeRight, orientation: .landscapeRight)
    }

    private func restorePortraitOrientation() {
        updateOrientation(mask: .portrait, orientation: .portrait)
    }

    private func updateOrientation(mask: UIInterfaceOrientationMask, orientation: UIInterfaceOrientation) {
        AppDelegate.orientationLock = mask

        if let windowScene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first {
            let preferences = UIWindowScene.GeometryPreferences.iOS(interfaceOrientations: mask)
            windowScene.requestGeometryUpdate(preferences)
        }

        UIDevice.current.setValue(orientation.rawValue, forKey: "orientation")
        UIViewController.attemptRotationToDeviceOrientation()
    }
}

struct ScorePlayer: Identifiable {
    let id = UUID()
    var name: String
    var score = 0
    var targetScore: Int
    var currentRun = 0
    var highRun = 0
    var members: [String] = []

    func averageText(inning: Int) -> String {
        guard inning > 0 else { return "0.00" }
        return String(format: "%.2f", Double(score) / Double(inning))
    }
}

struct TurnSnapshot {
    let players: [ScorePlayer]
    let currentPlayerIndex: Int
    let inning: Int
}

enum ScoreButtonRole: Equatable {
    case primary
    case secondary
}

struct RecordsView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "list.bullet.rectangle")
                .font(.largeTitle)
                .foregroundStyle(.secondary)

            Text("아직 저장된 기록이 없습니다.")
                .font(.headline)

            Text("게임 종료 시 결과를 저장하는 기능을 다음 단계에서 추가합니다.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .navigationTitle("기록")
    }
}

struct SettingsView: View {
    @AppStorage("primaryPlayerName") private var primaryPlayerName = "Spencer"
    @AppStorage("fourBallTargetScore") private var fourBallTargetScoreText = ""
    @AppStorage("threeCushionTargetScore") private var threeCushionTargetScoreText = ""
    @State private var isNotificationEnabled = false

    var body: some View {
        List {
            Section("앱") {
                Text("BillyScore")
                Text("Version 1.0.0")
            }

            Section("이름") {
                TextField("기본 이름", text: $primaryPlayerName)
            }

            Section("기본 점수") {
                TextField("4구 목표 점수", text: $fourBallTargetScoreText)
                    .keyboardType(.numberPad)

                TextField("3구 목표 점수", text: $threeCushionTargetScoreText)
                    .keyboardType(.numberPad)

                Text("4구는 50~2000, 3구는 1~40 범위로 입력합니다. 비워두면 해당 종목은 플레이할 수 없습니다.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("설정") {
                Toggle("알림", isOn: $isNotificationEnabled)
            }
        }
        .navigationTitle("설정")
    }
}

struct UserSetupSheet: View {
    @AppStorage("primaryPlayerName") private var primaryPlayerName = "Spencer"
    @AppStorage("fourBallTargetScore") private var fourBallTargetScoreText = ""
    @AppStorage("threeCushionTargetScore") private var threeCushionTargetScoreText = ""

    let isFirstVisit: Bool
    let onComplete: () -> Void

    @State private var draftName = ""
    @State private var draftFourBallTargetScore = ""
    @State private var draftThreeCushionTargetScore = ""
    @State private var validationMessage = ""
    @State private var isValidationAlertPresented = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("환영합니다!")
                            .font(.title2)
                            .fontWeight(.bold)

                        Text("당신의 닉네임과 당구 수지를 설정해주세요.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("이름") {
                    TextField("이름", text: $draftName)
                        .textInputAutocapitalization(.never)

                    if let nameErrorMessage {
                        Text(nameErrorMessage)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }

                Section("당구 수지") {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 12) {
                            Text("4구")
                                .frame(width: 36, alignment: .leading)

                            TextField("점수", text: $draftFourBallTargetScore)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }

                        if let fourBallErrorMessage {
                            Text(fourBallErrorMessage)
                                .font(.footnote)
                                .foregroundStyle(.red)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 12) {
                            Text("3구")
                                .frame(width: 36, alignment: .leading)

                            TextField("점수", text: $draftThreeCushionTargetScore)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }

                        if let threeCushionErrorMessage {
                            Text(threeCushionErrorMessage)
                                .font(.footnote)
                                .foregroundStyle(.red)
                        }
                    }
                }

                Section {
                    Text("4구 또는 3구 중 하나 이상 입력해야 저장할 수 있습니다. 비워둔 종목은 나중에 설정 전까지 시작할 수 없습니다.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(isFirstVisit ? "첫 설정" : "이름 설정")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") {
                        save()
                    }
                    .disabled(!canSave)
                }
            }
            .alert("설정을 확인하세요", isPresented: $isValidationAlertPresented) {
                Button("확인", role: .cancel) { }
            } message: {
                Text(validationMessage)
            }
            .onAppear {
                draftName = primaryPlayerName
                draftFourBallTargetScore = fourBallTargetScoreText
                draftThreeCushionTargetScore = threeCushionTargetScoreText
            }
        }
    }

    private func save() {
        let trimmedName = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            presentValidation("이름을 입력하세요.")
            return
        }

        guard hasAtLeastOneScore else {
            presentValidation("4구 또는 3구 점수 중 하나 이상 입력하세요.")
            return
        }

        if !draftFourBallTargetScore.isEmpty, !isValidFourBallScore(draftFourBallTargetScore) {
            presentValidation("4구 점수는 50부터 2000 사이로 입력하세요.")
            return
        }

        if !draftThreeCushionTargetScore.isEmpty, !isValidThreeCushionScore(draftThreeCushionTargetScore) {
            presentValidation("3구 점수는 1부터 40 사이로 입력하세요.")
            return
        }

        primaryPlayerName = trimmedName
        fourBallTargetScoreText = normalizedScoreText(draftFourBallTargetScore)
        threeCushionTargetScoreText = normalizedScoreText(draftThreeCushionTargetScore)
        onComplete()
    }

    private var canSave: Bool {
        let trimmedName = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isValidName(trimmedName), hasAtLeastOneScore else { return false }
        guard draftFourBallTargetScore.isEmpty || isValidFourBallScore(draftFourBallTargetScore) else { return false }
        guard draftThreeCushionTargetScore.isEmpty || isValidThreeCushionScore(draftThreeCushionTargetScore) else { return false }
        return true
    }

    private var nameErrorMessage: String? {
        let trimmedName = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return nil }
        if containsInvalidNameCharacter(trimmedName) {
            return "특수문자는 입력할 수 없습니다."
        }
        if trimmedName.count > 10 {
            return "이름은 최대 10글자까지 입력할 수 있습니다."
        }
        return nil
    }

    private var fourBallErrorMessage: String? {
        let value = normalizedScoreText(draftFourBallTargetScore)
        guard !value.isEmpty, !isValidFourBallScore(value) else { return nil }
        return "50~2000 사이로 입력하세요."
    }

    private var threeCushionErrorMessage: String? {
        let value = normalizedScoreText(draftThreeCushionTargetScore)
        guard !value.isEmpty, !isValidThreeCushionScore(value) else { return nil }
        return "1~40 사이로 입력하세요."
    }

    private var hasAtLeastOneScore: Bool {
        !normalizedScoreText(draftFourBallTargetScore).isEmpty || !normalizedScoreText(draftThreeCushionTargetScore).isEmpty
    }

    private func normalizedScoreText(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func isValidName(_ value: String) -> Bool {
        guard (1...10).contains(value.count) else { return false }
        return !containsInvalidNameCharacter(value)
    }

    private func containsInvalidNameCharacter(_ value: String) -> Bool {
        let pattern = "^[A-Za-z0-9가-힣]+$"
        return value.range(of: pattern, options: .regularExpression) == nil
    }

    private func isValidFourBallScore(_ value: String) -> Bool {
        guard let score = Int(normalizedScoreText(value)) else { return false }
        return (50...2000).contains(score)
    }

    private func isValidThreeCushionScore(_ value: String) -> Bool {
        guard let score = Int(normalizedScoreText(value)) else { return false }
        return (1...40).contains(score)
    }

    private func presentValidation(_ message: String) {
        validationMessage = message
        isValidationAlertPresented = true
    }
}

#Preview {
    ContentView()
}
