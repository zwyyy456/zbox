import { Component, computed, inject, signal } from '@angular/core';
import { I18nService } from '../i18n.service';
import { SCREENSHOTS } from '../data/content';

@Component({
  selector: 'app-screenshot-showcase',
  standalone: true,
  template: `
    <div class="showcase-shell">
      <div class="showcase-tabs" role="tablist">
        @for (item of screenshots; track item.id) {
          <button
            type="button"
            role="tab"
            class="showcase-tab"
            [class.active]="item.id === activeId()"
            [attr.aria-selected]="item.id === activeId()"
            (click)="activeId.set(item.id)"
          >
            {{ i18n.t(item.tabLabel) }}
          </button>
        }
      </div>

      @if (activeItem(); as item) {
        <div class="showcase-body">
          <div class="showcase-frame">
            <div class="window-dots">
              <span class="window-dot dot-red"></span>
              <span class="window-dot dot-yellow"></span>
              <span class="window-dot dot-green"></span>
              <span class="window-caption">zento · {{ i18n.t(item.tabLabel) }}</span>
            </div>
            <div class="showcase-img-wrap">
              <img
                class="showcase-img"
                [src]="item.image"
                [alt]="i18n.t(item.title)"
                loading="lazy"
              />
            </div>
          </div>

          <div>
            <span class="showcase-badge">{{ i18n.t(item.badge) }}</span>
            <h3 class="showcase-title">{{ i18n.t(item.title) }}</h3>
            <p class="showcase-desc">{{ i18n.t(item.description) }}</p>
            <ul class="showcase-bullets">
              @for (bullet of item.bullets; track bullet.en) {
                <li>
                  <span class="bullet-mark">→</span>
                  <span>{{ i18n.t(bullet) }}</span>
                </li>
              }
            </ul>
          </div>
        </div>
      }
    </div>
  `,
})
export class ScreenshotShowcaseComponent {
  protected readonly i18n = inject(I18nService);
  protected readonly screenshots = SCREENSHOTS;
  protected readonly activeId = signal(SCREENSHOTS[0].id);

  protected readonly activeItem = computed(
    () => this.screenshots.find((s) => s.id === this.activeId()) ?? this.screenshots[0]
  );
}
