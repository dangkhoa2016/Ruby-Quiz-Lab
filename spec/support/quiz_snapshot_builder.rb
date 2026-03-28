module QuizSnapshotBuilder
  def build_localized_question_snapshot(base_title:, vi_title: base_title, en_title:, ja_title:)
    {
      "title" => vi_title,
      "description" => "Mo ta cau hoi bang tieng Viet.",
      "text" => "Vietnamese Question?",
      "explanation" => "Giai thich dap an dung bang tieng Viet.",
      "answers" => localized_answers("vi"),
      "correct_answer_id" => 102,
      "localized_content" => {
        "vi" => localized_content_payload(
          title: vi_title,
          description: "Mo ta cau hoi bang tieng Viet.",
          text: "Vietnamese Question?",
          explanation: "Giai thich dap an dung bang tieng Viet.",
          answers: localized_answers("vi")
        ),
        "en" => localized_content_payload(
          title: en_title,
          description: "English question description.",
          text: "English Question?",
          explanation: "English explanation.",
          answers: localized_answers("en")
        ),
        "ja" => localized_content_payload(
          title: ja_title,
          description: "日本語の問題説明です。",
          text: "日本の質問ですか？",
          explanation: "日本語で正解を説明します。",
          answers: localized_answers("ja")
        )
      }
    }
  end

  private

  def localized_content_payload(title:, description:, text:, explanation:, answers:)
    {
      "title" => title,
      "description" => description,
      "text" => text,
      "explanation" => explanation,
      "answers" => answers
    }
  end

  def localized_answers(locale)
    case locale
    when "en"
      [
        { "id" => 101, "text" => "Answer A" },
        { "id" => 102, "text" => "Answer B" },
        { "id" => 103, "text" => "Answer C" },
        { "id" => 104, "text" => "Answer D" }
      ]
    when "ja"
      [
        { "id" => 101, "text" => "回答A" },
        { "id" => 102, "text" => "回答B" },
        { "id" => 103, "text" => "回答C" },
        { "id" => 104, "text" => "回答D" }
      ]
    else
      [
        { "id" => 101, "text" => "Lua chon A" },
        { "id" => 102, "text" => "Lua chon B" },
        { "id" => 103, "text" => "Lua chon C" },
        { "id" => 104, "text" => "Lua chon D" }
      ]
    end
  end
end