import { Injectable, signal } from '@angular/core';

export type Lang = 'zh' | 'en';

export interface LocalizedText {
  zh: string;
  en: string;
}

@Injectable({ providedIn: 'root' })
export class I18nService {
  readonly lang = signal<Lang>(this.detectInitialLang());

  private detectInitialLang(): Lang {
    if (typeof window === 'undefined') {
      return 'zh';
    }
    try {
      const saved = window.localStorage.getItem('zento-lang');
      if (saved === 'zh' || saved === 'en') {
        return saved;
      }
    } catch {
      // Ignore storage access errors in restricted contexts.
    }
    const browserLang = navigator.language?.toLowerCase() ?? 'en';
    return browserLang.startsWith('zh') ? 'zh' : 'en';
  }

  setLang(next: Lang): void {
    this.lang.set(next);
    if (typeof document !== 'undefined') {
      document.documentElement.lang = next === 'zh' ? 'zh-CN' : 'en';
    }
    try {
      window.localStorage.setItem('zento-lang', next);
    } catch {
      // Ignore storage write errors.
    }
  }

  toggle(): void {
    this.setLang(this.lang() === 'zh' ? 'en' : 'zh');
  }

  t(text: LocalizedText): string {
    return this.lang() === 'zh' ? text.zh : text.en;
  }
}
