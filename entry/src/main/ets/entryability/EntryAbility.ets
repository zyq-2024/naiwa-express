import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN: number = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, 'NaiwaExpress', 'Ability onCreate');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'NaiwaExpress', 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      this.setFullScreen(windowStage);
    });
  }

  private setFullScreen(windowStage: window.WindowStage): void {
    try {
      const win: window.Window = windowStage.getMainWindowSync();
      win.setWindowLayoutFullScreen(true);
      win.setWindowSystemBarEnable([]);
    } catch (err) {
      hilog.warn(DOMAIN, 'NaiwaExpress', 'full screen failed');
    }
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'NaiwaExpress', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
  }

  onBackground(): void {
  }
}
