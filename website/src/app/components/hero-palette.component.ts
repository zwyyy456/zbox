import { Component, computed, inject, signal } from '@angular/core';
import { I18nService } from '../i18n.service';
import { PLAYGROUND_COMMANDS, PlaygroundCommand } from '../data/content';

@Component({
  selector: 'app-hero-palette',
  standalone: true,
  template: `
    <div class="palette-stage">
      <div class="palette-shell" role="region" [attr.aria-label]="i18n.t({ zh: 'Root Search 交互体验', en: 'Interactive Root Search Preview' })">
        <div class="palette-search-bar">
          <div class="palette-cmd-key" aria-hidden="true">⌘</div>
          <input
            class="palette-input"
            type="text"
            [value]="query()"
            (input)="onInput($event)"
            (keydown)="onKeyDown($event)"
            [placeholder]="i18n.t({ zh: '试试输入 wx、left、scroll、ocr、json、hex...', en: 'Try typing wx, left, scroll, ocr, json, hex...' })"
            autocomplete="off"
            spellcheck="false"
          />
          @if (query()) {
            <button type="button" class="palette-clear" (click)="clearQuery()">ESC</button>
          }
        </div>

        <div class="palette-chips">
          <span class="palette-chip-label">{{ i18n.t({ zh: '快捷试用：', en: 'Try:' }) }}</span>
          @for (chip of quickChips; track chip) {
            <button
              type="button"
              class="palette-chip"
              [class.active]="query().toLowerCase() === chip"
              (click)="applyChip(chip)"
            >
              {{ chip }}
            </button>
          }
        </div>

        <div class="palette-list" role="listbox">
          @for (cmd of filteredCommands(); track cmd.id; let idx = $index) {
            <button
              type="button"
              class="palette-row"
              [class.selected]="idx === selectedIndex()"
              (mouseenter)="selectedIndex.set(idx)"
              (click)="runCommand(cmd, idx)"
              role="option"
              [attr.aria-selected]="idx === selectedIndex()"
            >
              <span class="palette-icon" [class]="'palette-icon accent-' + cmd.accent">{{ cmd.icon }}</span>
              <span class="palette-row-main">
                <span class="palette-row-title">{{ i18n.t(cmd.title) }}</span>
                <span class="palette-row-sub">{{ i18n.t(cmd.subtitle) }}</span>
              </span>
              <span class="palette-row-meta">
                @if (cmd.alias) {
                  <span class="palette-alias">{{ cmd.alias }}</span>
                }
                @if (cmd.shortcut) {
                  <kbd class="palette-kbd">{{ cmd.shortcut }}</kbd>
                }
              </span>
            </button>
          } @empty {
            <div style="padding: 36px 12px; text-align: center; color: #a1a1aa; font-size: 13px;">
              {{ i18n.t({ zh: '未匹配到演示命令，试试点击上方快捷标签。', en: 'No demo command matched. Try one of the quick chips above.' }) }}
            </div>
          }
        </div>

        @if (activeResult(); as res) {
          <div class="palette-result" aria-live="polite">
            <div class="palette-result-top">
              <span class="palette-result-title">✓ {{ i18n.t(res.resultTitle) }}</span>
              <span class="palette-result-tag">{{ i18n.t(res.resultTag) }}</span>
            </div>
            <div class="palette-result-detail">{{ i18n.t(res.resultDetail) }}</div>
          </div>
        }

        <div class="palette-footer">
          <span>{{ i18n.t({ zh: '↑↓ 选择 · Return 执行 · ⌘K 操作列表', en: '↑↓ Select · Return Run · ⌘K Actions' }) }}</span>
          <span>zento · Swift 6</span>
        </div>
      </div>
    </div>
  `,
})
export class HeroPaletteComponent {
  protected readonly i18n = inject(I18nService);
  protected readonly quickChips = ['wx', 'left', 'scroll', 'ocr', 'clip', 'json', 'python'];

  protected readonly query = signal('');
  protected readonly selectedIndex = signal(0);
  protected readonly activeResult = signal<PlaygroundCommand | null>(PLAYGROUND_COMMANDS[0]);

  protected readonly filteredCommands = computed(() => {
    const q = this.query().trim().toLowerCase();
    if (!q) {
      return PLAYGROUND_COMMANDS.slice(0, 5);
    }
    return PLAYGROUND_COMMANDS.filter((cmd) => {
      const hay = [
        cmd.title.zh,
        cmd.title.en,
        cmd.subtitle.zh,
        cmd.subtitle.en,
        cmd.alias ?? '',
        ...cmd.keywords,
      ]
        .join(' ')
        .toLowerCase();
      return hay.includes(q);
    }).slice(0, 5);
  });

  protected onInput(event: Event): void {
    const val = (event.target as HTMLInputElement).value;
    this.query.set(val);
    this.selectedIndex.set(0);
    const first = this.filteredCommands()[0] ?? null;
    if (first) {
      this.activeResult.set(first);
    }
  }

  protected onKeyDown(event: KeyboardEvent): void {
    const items = this.filteredCommands();
    if (event.key === 'Escape') {
      this.clearQuery();
      return;
    }
    if (!items.length) {
      return;
    }
    if (event.key === 'ArrowDown') {
      event.preventDefault();
      this.selectedIndex.set((this.selectedIndex() + 1) % items.length);
    } else if (event.key === 'ArrowUp') {
      event.preventDefault();
      this.selectedIndex.set((this.selectedIndex() - 1 + items.length) % items.length);
    } else if (event.key === 'Enter') {
      event.preventDefault();
      const target = items[this.selectedIndex()] ?? items[0];
      if (target) {
        this.activeResult.set(target);
      }
    }
  }

  protected applyChip(chip: string): void {
    this.query.set(chip);
    this.selectedIndex.set(0);
    const first = this.filteredCommands()[0] ?? null;
    if (first) {
      this.activeResult.set(first);
    }
  }

  protected clearQuery(): void {
    this.query.set('');
    this.selectedIndex.set(0);
    this.activeResult.set(PLAYGROUND_COMMANDS[0]);
  }

  protected runCommand(cmd: PlaygroundCommand, idx: number): void {
    this.selectedIndex.set(idx);
    this.activeResult.set(cmd);
  }
}
