import SwiftUI

struct SubjectDecksView: View {
    let subject: Subject
    @EnvironmentObject private var app: AppState

    var body: some View {
        List {
            let list = app.decksFor(subject)
            if list.isEmpty {
                Text("这个科目下还没有卷，登录后在电脑端导入会自动同步过来")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            ForEach(list) { deck in
                NavigationLink {
                    QuestionListView(deck: deck)
                } label: {
                    HStack(spacing: 12) {
                        LineIcon(glyph: .paperDoc, size: 17, tint: Theme.primaryDark, lineWidth: 1.6)
                            .frame(width: 34, height: 34)
                            .background(Theme.primarySoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(deck.name).font(.body.weight(.medium))
                            HStack(spacing: 6) {
                                Text("\(deck.count) 题")
                                if !deck.note.isEmpty {
                                    Text("·")
                                    Text(deck.note).lineLimit(1)
                                }
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .navigationTitle(subject.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct QuestionListView: View {
    let deck: Deck
    @EnvironmentObject private var app: AppState

    @State private var questions: [Question] = []
    @State private var loading = true

    var body: some View {
        List {
            ForEach(Array(questions.enumerated()), id: \.element.id) { index, question in
                NavigationLink {
                    StudyView(questions: questions, startIndex: index)
                } label: {
                    QuestionRow(question: question)
                }
            }
        }
        .navigationTitle(deck.name)
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if loading && questions.isEmpty {
                ProgressView("读取题目…")
            }
        }
        .task {
            if questions.isEmpty {
                questions = app.questions(for: deck.id)
                if questions.isEmpty {
                    questions = await app.loadQuestions(deckId: deck.id)
                }
            }
            loading = false
        }
    }
}

struct QuestionRow: View {
    let question: Question
    @EnvironmentObject private var app: AppState

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Text(question.typeLabel)
                .font(.caption2.weight(.semibold))
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                .foregroundStyle(Color.accentColor)

            VStack(alignment: .leading, spacing: 3) {
                Text(question.stem)
                    .font(.subheadline)
                    .lineLimit(2)
                if let mark = app.mark(for: question.id) {
                    Text(mark.grade == 2 ? "会了" : (mark.grade == 1 ? "模糊" : "不会"))
                        .font(.caption2)
                        .foregroundStyle(mark.grade == 2 ? Color.green : (mark.grade == 1 ? Color.orange : Color.red))
                }
            }
        }
        .padding(.vertical, 2)
    }
}
