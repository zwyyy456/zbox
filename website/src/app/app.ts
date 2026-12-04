import { Component, computed, inject, signal } from '@angular/core';
import { I18nService } from './i18n.service';
import {
  BUILD_COMMANDS,
  FEATURE_MODULES,
  FeatureModule,
  PRINCIPLES,
  RELEASES_URL,
  REPO_URL,
} from './data/content';
import { HeroPaletteComponent } from './components/hero-palette.component';
import { ScreenshotShowcaseComponent } from './components/screenshot-showcase.component';
import { ExtensionsSectionComponent } from './components/extensions-section.component';

type ModuleFilter = 'all' | FeatureModule['group'];

@Component({
  selector: 'app-root',
  imports: [HeroPaletteComponent, ScreenshotShowcaseComponent, ExtensionsSectionComponent],
  templateUrl: './app.html',
  styleUrl: './app.css',
})
export class App {
  protected readonly i18n = inject(I18nService);
  protected readonly repoUrl = REPO_URL;
  protected readonly releasesUrl = RELEASES_URL;
  protected readonly principles = PRINCIPLES;
  protected readonly buildCommands = BUILD_COMMANDS;

  protected readonly activeGroup = signal<ModuleFilter>('all');
  protected readonly buildCopied = signal(false);

  protected readonly moduleFilters: { id: ModuleFilter; label: { zh: string; en: string } }[] = [
    { id: 'all', label: { zh: '全部模块 (14)', en: 'All Modules (14)' } },
    { id: 'core', label: { zh: '启动 · 窗口 · 显示器', en: 'Core & Displays' } },
    { id: 'capture', label: { zh: '截图 · 录屏 · OCR 取词', en: 'Capture & Lookup' } },
    { id: 'data', label: { zh: '文件 · 剪贴板 · 片段', en: 'Files & Clipboard' } },
    { id: 'dev', label: { zh: '开发者工具 · 自动化', en: 'DevTools & System' } },
  ];

  protected readonly filteredModules = computed(() => {
    const group = this.activeGroup();
    if (group === 'all') {
      return FEATURE_MODULES;
    }
    return FEATURE_MODULES.filter((m) => m.group === group);
  });

  protected cardClasses(mod: FeatureModule): string {
    const classes = ['bento-card'];
    if (this.activeGroup() === 'all' && mod.span === 'wide') {
      classes.push('span-wide');
    }
    if (mod.tone && mod.tone !== 'ceramic') {
      classes.push('tone-' + mod.tone);
    }
    return classes.join(' ');
  }

  protected async copyBuildCommands(): Promise<void> {
    try {
      await navigator.clipboard.writeText(this.buildCommands);
      this.buildCopied.set(true);
      setTimeout(() => this.buildCopied.set(false), 1800);
    } catch {
      // Clipboard unavailable.
    }
  }
}
