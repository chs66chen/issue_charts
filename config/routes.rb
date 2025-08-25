RedmineApp::Application.routes.draw do
  # 🔹 專案底下的 charts（主要入口）
  resources :projects do
    resources :charts do
      collection do
        get :update_options         # 新建表單 AJAX 更新
      end
      member do
        get :update_edit_options    # 編輯表單 AJAX 更新
        get :export                 # 匯出 CSV
        get :export_png             # 匯出 PNG（若改為前端 JS 可省略）
        post :copy                  # 複製 chart（可選）
		patch :update_edit_options # ← 加這行
      end
    end
  end

  # 🔹 顯示分組後的 issue 清單（非 nested，避免路徑過長）
  get 'charts/issues/:group/:status', to: 'charts#issues', as: 'chart_issues'

  # ✅ 可選：非 nested chart 路由（若 plugin 支援全域 chart）
  # resources :charts, only: [:show, :edit, :update, :destroy]
end