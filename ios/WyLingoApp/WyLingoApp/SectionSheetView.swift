import SwiftUI
import UIKit

/// La ficha de una sección, como la hoja de la web: cabecera con Wylson,
/// botón de empezar, Historia, Radio, Gramática y Hablar, los objetivos y el
/// vocabulario de la sección.
@MainActor
struct SectionSheetView: View {
    @EnvironmentObject var course: Course
    @EnvironmentObject var progress: Progress
    @Environment(\.dismiss) private var dismiss

    let etapa: Int
    let section: Int

    @State private var showLesson = false
    @State private var showStory = false
    @State private var showRadio = false
    @State private var showGrammar = false
    @State private var showText = false

    private var etapaData: Etapa? { course.etapa(etapa) }
    private var sectionData: Section? { etapaData?.s.first { $0.n == section } }
    private var done: Bool { progress.isDone(etapa, section) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                head
                Button {
                    showLesson = true
                } label: {
                    Label(done ? "Repetir sección" : "Empezar sección", systemImage: "star.fill")
                }
                .buttonStyle(BigButtonStyle())

                actions
                objectives
                grammarBlock
                vocabulary
            }
            .padding(18)
            .padding(.bottom, 40)
        }
        .background(Theme.bg)
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .black))
                    .padding(12)
            }
            .buttonStyle(.plain)
        }
        .fullScreenCover(isPresented: $showLesson) {
            LessonView(etapa: etapa, section: section)
                .environmentObject(course)
                .environmentObject(progress)
        }
        .sheet(isPresented: $showStory) {
            StoryView(etapa: etapa, section: section)
                .environmentObject(course)
                .environmentObject(progress)
        }
        .sheet(isPresented: $showRadio) {
            RadioView(etapa: etapa, section: section)
                .environmentObject(course)
                .environmentObject(progress)
        }
        .sheet(isPresented: $showGrammar) {
            GrammarView(etapa: etapa, section: section)
                .environmentObject(course)
        }
        .sheet(isPresented: $showText) {
            TextSheetView(etapa: etapa, section: section)
                .environmentObject(course)
        }
    }

    private var head: some View {
        HStack(spacing: 12) {
            if let path = Bundle.main.path(forResource: "idea", ofType: "png", inDirectory: "wylson") {
                Image(uiImage: UIImage(contentsOfFile: path) ?? UIImage())
                    .resizable().scaledToFit().frame(width: 56, height: 56)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("Etapa \(etapa) · \(etapaData?.cefr ?? "") · Sección \(section)\(done ? " · completada" : "")")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.muted)
                Text(sectionData?.title ?? "")
                    .font(.system(size: 22, weight: .black, design: .rounded))
            }
            Spacer(minLength: 24)
        }
    }

    private var actions: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            actionButton("Historia", "book.fill") { showStory = true }
            actionButton("Radio", "dot.radiowaves.left.and.right") { showRadio = true }
            actionButton("Gramática", "lightbulb.fill") { showGrammar = true }
            actionButton("Texto", "text.alignleft") { showText = true }
            actionButton("Hablar", "mic.fill") { showLesson = true }
        }
    }

    private func actionButton(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: symbol).font(.system(size: 18, weight: .bold))
                Text(title)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
            }
            .frame(maxWidth: .infinity, minHeight: 66)
            .foregroundStyle(Theme.ink)
            .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Theme.line, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }

    private var objectives: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Qué vas a aprender")
                .font(.system(size: 17, weight: .black, design: .rounded))
            FlowChips(items: Array((sectionData?.v ?? []).prefix(6)).map(\.text))
        }
    }

    private var grammarBlock: some View {
        Group {
            if let items = sectionData?.g, !items.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Gramática")
                        .font(.system(size: 17, weight: .black, design: .rounded))
                    ForEach(items.prefix(4), id: \.id) { item in
                        Button {
                            Audio.shared.play(item)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Theme.amberText)
                                Text(item.text)
                                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                            }
                            .padding(12)
                            .background(Theme.yellowSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var vocabulary: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Vocabulario de la sección")
                .font(.system(size: 17, weight: .black, design: .rounded))
            ForEach(sectionData?.allItems ?? [], id: \.id) { item in
                Button {
                    Audio.shared.play(item)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Theme.yellowDark)
                        Text(item.text)
                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.ink)
                        Spacer()
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 12)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Chips en varias líneas, como los "objective-chip" de la web.
@MainActor
struct FlowChips: View {
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(stride(from: 0, to: items.count, by: 2)), id: \.self) { index in
                HStack(spacing: 6) {
                    ForEach(Array(items[index..<min(index + 2, items.count)]), id: \.self) { text in
                        Text(text)
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Theme.cream, in: Capsule())
                            .overlay(Capsule().strokeBorder(Theme.yellow.opacity(0.5), lineWidth: 1.5))
                    }
                }
            }
        }
    }
}
