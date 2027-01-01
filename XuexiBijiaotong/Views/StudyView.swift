import SwiftUI
import UIKit

/* 背题：一题一屏，先看题自己回想，点「显示答案」翻面，然后自评。
   自评只记本地（会了 / 模糊 / 不会），和电脑版的三档口径一致。 */
struct StudyView: View {
    let questions: [Question]
    @State private var index: Int
    @State private var revealed = false
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    init(questions: [Question], startIndex: Int) {
        self.questions = questions
        _index = State(initialValue: max(0, min(startIndex, max(0, questions.count - 1))))
    }

    private var current: Question? {
        guard index >= 0, index < questions.count else { return nil }
        return questions[index]
    }

    var body: some View {
        VStack(spacing: 0) {
            if let q = current {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("\(index + 1) / \(questions.count)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(q.typeLabel)
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Color.accentColor.opacity(0.12), in: Capsule())
                                .foregroundStyle(Color.accentColor)
                            if !q.numLabel.isEmpty {
                                Text(q.numLabel)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        if !q.section.isEmpty {
                            Text(q.section)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        if !q.passage.isEmpty {
                            Text(q.passage)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .padding(11)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }

                        Text(q.stem)
                            .font(.body)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if !q.options.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(q.options) { option in
                                    HStack(alignment: .top, spacing: 8) {
                                        Text(option.key)
                                            .font(.subheadline.weight(.semibold))
                                            .frame(width: 18, alignment: .leading)
                                        Text(option.text)
                                            .font(.subheadline)
                                        Spacer(minLength: 0)
                                    }
                                    .padding(10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                }
                            }
                        }

                        if revealed {
                            answerBlock(q)
                                .transition(.opacity)
                        } else {
                            Button {
                                withAnimation(.easeOut(duration: 0.18)) { revealed = true }
                            } label: {
                                Label("显示答案", systemImage: "eye")
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                            }
                            .buttonStyle(.bordered)
                            .padding(.top, 6)
                        }
                    }
                    .padding(18)
                }

                bottomBar(q)
            } else {
                Text("这卷没有题目").foregroundStyle(.secondary)
            }
        }
        .navigationTitle("背题")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    if let q = current { app.clearMark(for: q.id) }
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .disabled(current == nil)
            }
        }
    }

    @ViewBuilder
    private func answerBlock(_ q: Question) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 5) {
                Text("答案").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Text(q.answer.isEmpty ? "（没有给答案）" : q.answer)
                    .font(.body)
                    .textSelection(.enabled)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.green.opacity(0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            if !q.explanation.isEmpty {
                detail(title: "解析", text: q.explanation)
            }
            if !q.aiExplain.isEmpty {
                detail(title: "AI 解析", text: q.aiExplain)
            }
            if !q.translation.isEmpty {
                detail(title: "译文", text: q.translation)
            }
            if !q.passageTranslation.isEmpty {
                detail(title: "材料译文", text: q.passageTranslation)
            }
        }
    }

    private func detail(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Text(text).font(.footnote).textSelection(.enabled)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    @ViewBuilder
    private func bottomBar(_ q: Question) -> some View {
        VStack(spacing: 10) {
            Divider()
            HStack(spacing: 8) {
                Button {
                    go(-1)
                } label: {
                    Image(systemName: "chevron.left").frame(maxWidth: .infinity).padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
                .disabled(index <= 0)

                Button {
                    go(1)
                } label: {
                    Image(systemName: "chevron.right").frame(maxWidth: .infinity).padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
                .disabled(index >= questions.count - 1)
            }

            HStack(spacing: 8) {
                gradeButton("不会", color: .red, grade: 0, question: q)
                gradeButton("模糊", color: .orange, grade: 1, question: q)
                gradeButton("会了", color: .green, grade: 2, question: q)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
        .background(.bar)
    }

    private func gradeButton(_ title: String, color: Color, grade: Int, question: Question) -> some View {
        Button {
            app.setMark(grade, for: question.id)
            go(1)
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
        }
        .buttonStyle(.bordered)
        .tint(color)
    }

    private func go(_ step: Int) {
        let next = index + step
        guard next >= 0, next < questions.count else { return }
        index = next
        revealed = false
    }
}
