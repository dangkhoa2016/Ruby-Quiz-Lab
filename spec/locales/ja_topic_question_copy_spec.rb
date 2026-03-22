require 'rails_helper'

RSpec.describe 'Japanese Topic/Question copy' do
  it 'uses the refined Japanese wording for auth and dashboard messages' do
    I18n.with_locale(:ja) do
      expect(I18n.t('admin.auth.sign_in')).to eq('ログインする')
      expect(I18n.t('admin.dashboard.total_topics')).to eq('トピック数')
      expect(I18n.t('admin.dashboard.total_students')).to eq('受講者数')
      expect(I18n.t('user.dashboard.title')).to eq('マイダッシュボード')
      expect(I18n.t('user.dashboard.welcome', name: 'Aki')).to eq('Akiさん、ようこそ')
      expect(I18n.t('shared.async_select.placeholder')).to eq('選択してください')
      expect(I18n.t('shared.async_select.search_placeholder')).to eq('検索...')
      expect(I18n.t('shared.async_select.empty_message')).to eq('一致する項目はありません')
      expect(I18n.t('shared.async_select.loading_message')).to eq('読み込み中...')
    end
  end

  it 'uses the refined Japanese wording for topic messages' do
    I18n.with_locale(:ja) do
      expect(I18n.t('admin.topics.created_success')).to eq('トピックを作成しました。')
      expect(I18n.t('admin.topics.cannot_delete_with_questions')).to eq('問題が登録されているトピックは削除できません。')
      expect(I18n.t('admin.layout.menu.questions')).to eq('問題')
      expect(I18n.t('admin.topic.table.questions_count')).to eq('問題数')
    end
  end

  it 'uses the refined Japanese wording for question messages' do
    I18n.with_locale(:ja) do
      expect(I18n.t('admin.question.messages.created_success')).to eq('問題を作成しました。')
      expect(I18n.t('admin.question.messages.publish_warning_title')).to eq('公開時の注意')
      expect(I18n.t('admin.question.messages.publish_blocked_status')).to eq('この問題は内容が不足しているため公開できません。')
      expect(I18n.t('admin.question.messages.import_queued')).to eq('アップロードが完了しました。インポート待ちキューに追加されました。')
      expect(I18n.t('admin.question.messages.import_duplicate_existing')).to eq('この問題は問題バンクにすでに登録されています。')
      expect(I18n.t('admin.question.messages.format_invalid')).to eq('.csv または .json ファイルのみ利用できます')
      expect(I18n.t('admin.question.import_progress.empty')).to eq('最近のインポートはありません。')
      expect(I18n.t('admin.question.import_progress.stage_descriptions.completed')).to eq('インポートが完了しました。')
      expect(I18n.t('admin.question.import_progress.metrics.stage')).to eq('現在のステップ')
      expect(I18n.t('admin.question.import_progress.flash.success_message', file_name: 'questions.csv', count: 3, errors: 1)).to eq('questions.csv のインポートが完了しました。取り込み件数: 3 件、エラー: 1 件')
    end
  end

  it 'uses the refined Japanese wording for devise auth messages' do
    I18n.with_locale(:ja) do
      expect(I18n.t('devise.mailer.confirmation_instructions.subject')).to eq('メールアドレス確認のご案内')
      expect(I18n.t('devise.mailer.reset_password_instructions.subject')).to eq('パスワード再設定のご案内')
      expect(I18n.t('devise.mailer.unlock_instructions.subject')).to eq('アカウントのロック解除のご案内')
      expect(I18n.t('devise.mailer.email_changed.subject')).to eq('メールアドレス変更のお知らせ')
      expect(I18n.t('devise.mailer.password_change.subject')).to eq('パスワード変更のお知らせ')
      expect(I18n.t('devise.confirmations.confirmed')).to eq('メールアドレスを確認しました。')
      expect(I18n.t('devise.failure.timeout')).to eq('セッションの有効期限が切れました。もう一度ログインしてください。')
      expect(I18n.t('devise.passwords.updated')).to eq('パスワードを変更しました。現在ログインしています。')
      expect(I18n.t('devise.registrations.updated')).to eq('アカウントを更新しました。')
      expect(I18n.t('devise.unlocks.unlocked')).to eq('アカウントのロックを解除しました。ログインしてください。')
      expect(I18n.t('devise.omniauth_callbacks.success', kind: 'GitHub')).to eq('GitHub アカウントで認証しました。')
    end
  end

  it 'uses the refined Japanese wording for shared validation messages' do
    I18n.with_locale(:ja) do
      expect(I18n.t('activerecord.errors.messages.record_invalid', errors: '名前を入力してください')).to eq('入力内容に誤りがあります: 名前を入力してください')
      expect(I18n.t('activerecord.errors.messages.restrict_dependent_destroy.has_many', record: '問題')).to eq('関連する問題が存在するため削除できません。')
      expect(I18n.t('errors.messages.inclusion')).to eq('は一覧に含まれていません')
      expect(I18n.t('errors.messages.invalid')).to eq('は正しくありません')
      expect(I18n.t('errors.template.body')).to eq('入力内容をご確認ください')
      expect(I18n.t('errors.template.header', model: 'トピック', count: 2)).to eq('トピックに2件のエラーがあります')
    end
  end
end