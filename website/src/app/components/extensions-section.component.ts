import { Component, computed, inject, signal } from '@angular/core';
import { I18nService } from '../i18n.service';
import { MANIFEST_SNIPPET, PYTHON_SDK_SNIPPET, REPO_URL } from '../data/content';

@Component({
  selector: 'app-extensions-section',
  standalone: true,
  template: `
    <div class="ext-grid">
      <div class="ext-info-card">
        <div>
          <span class="section-eyebrow">JSON-RPC 2.0 · SDK</span>
          <h3 class="bento-title" style="font-size: 24px; margin-bottom: 12px;">
            {{ i18n.t({
              zh: '不嵌 WebView，不绑 Node.js：任意语言编写原生界面扩展',
              en: 'No WebView, No Node.js: Native UI Extensions in Any Language'
            }) }}
          </h3>
          <p class="bento-summary" style="font-size: 14.5px;">
            {{ i18n.t({
              zh: '导入本地目录或 .zento-extension ZIP 安装包。扩展运行在独立子进程中，通过按行分隔的 UTF-8 JSON-RPC 2.0 向宿主推送列表、详情、表单与操作快照，由 zento 以原生 SwiftUI 渲染并隔离进程崩溃。',
              en: 'Install from a local folder or .zento-extension ZIP archive. Extensions run as isolated child processes speaking line-delimited UTF-8 JSON-RPC 2.0 over stdio—emitting declarative UI snapshots rendered natively in SwiftUI.'
            }) }}
          </p>

          <div style="font-size: 12.5px; font-weight: 600; color: var(--ink-muted); margin-bottom: 10px;">
            {{ i18n.t({ zh: '显式能力授权清单（安装与升级逐项确认）：', en: 'Explicit Host Capability Grants:' }) }}
          </div>
          <div class="cap-list">
            @for (cap of capabilities; track cap) {
              <span class="cap-badge">{{ cap }}</span>
            }
          </div>
        </div>

        <div style="display: flex; flex-wrap: wrap; gap: 10px; padding-top: 8px;">
          <a class="btn btn-carbon btn-sm" [href]="repoUrl + '/blob/dev/docs/contracts/extensions.md'" target="_blank" rel="noopener">
            {{ i18n.t({ zh: '阅读扩展协议合同 v1', en: 'Extension Contract v1' }) }} →
          </a>
          <a class="btn btn-secondary btn-sm" [href]="repoUrl + '/tree/dev/examples/extensions'" target="_blank" rel="noopener">
            {{ i18n.t({ zh: '查看 Python / Swift 示例', en: 'Python & Swift Examples' }) }}
          </a>
        </div>
      </div>

      <div class="code-card">
        <div class="code-header">
          <div class="code-tabs">
            <button
              type="button"
              class="code-tab"
              [class.active]="activeTab() === 'python'"
              (click)="activeTab.set('python')"
            >
              main.py (zento_sdk)
            </button>
            <button
              type="button"
              class="code-tab"
              [class.active]="activeTab() === 'manifest'"
              (click)="activeTab.set('manifest')"
            >
              manifest.json
            </button>
          </div>
          <button type="button" class="copy-btn" (click)="copyCode()">
            {{ copied() ? i18n.t({ zh: '已复制 ✓', en: 'Copied ✓' }) : i18n.t({ zh: '复制代码', en: 'Copy' }) }}
          </button>
        </div>
        <pre class="code-pre"><code>{{ currentSnippet() }}</code></pre>
      </div>
    </div>
  `,
})
export class ExtensionsSectionComponent {
  protected readonly i18n = inject(I18nService);
  protected readonly repoUrl = REPO_URL;
  protected readonly activeTab = signal<'python' | 'manifest'>('python');
  protected readonly copied = signal(false);

  protected readonly capabilities = [
    'selection.read',
    'clipboard.read',
    'clipboard.write',
    'clipboard.paste',
    'storage',
    'credentials (Keychain)',
  ];

  protected readonly currentSnippet = computed(() =>
    this.activeTab() === 'python' ? PYTHON_SDK_SNIPPET : MANIFEST_SNIPPET
  );

  protected async copyCode(): Promise<void> {
    try {
      await navigator.clipboard.writeText(this.currentSnippet());
      this.copied.set(true);
      setTimeout(() => this.copied.set(false), 1800);
    } catch {
      // Clipboard API unavailable in non-secure context.
    }
  }
}
