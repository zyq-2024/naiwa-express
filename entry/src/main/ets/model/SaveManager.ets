import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { SaveData } from './GameTypes';

const STORE_NAME: string = 'naiwa_express_save';

/**
 * 存档管理：把游戏进度写入 Preferences，退出后再次进入可以继续订单
 */
export class SaveManager {
  private static store: preferences.Preferences | null = null;

  static async ensure(context: common.UIAbilityContext): Promise<void> {
    if (SaveManager.store === null) {
      SaveManager.store = await preferences.getPreferences(context, STORE_NAME);
    }
  }

  static async write(data: SaveData, context: common.UIAbilityContext): Promise<void> {
    await SaveManager.ensure(context);
    const store: preferences.Preferences | null = SaveManager.store;
    if (store === null) {
      return;
    }
    await store.put('active', data.active);
    await store.put('nodeId', data.nodeId);
    await store.put('chapter', data.chapter);
    await store.put('hp', data.hp);
    await store.put('gold', data.gold);
    await store.put('battery', data.battery);
    await store.put('guji', data.guji);
    await store.put('boss', data.boss);
    await store.put('opened', data.opened);
    await store.put('watch', data.watch);
    await store.flush();
  }

  static async read(context: common.UIAbilityContext): Promise<SaveData> {
    await SaveManager.ensure(context);
    const data: SaveData = new SaveData();
    const store: preferences.Preferences | null = SaveManager.store;
    if (store === null) {
      return data;
    }
    data.active = await store.get('active', false) as boolean;
    data.nodeId = await store.get('nodeId', 'start') as string;
    data.chapter = await store.get('chapter', 1) as number;
    data.hp = await store.get('hp', 5) as number;
    data.gold = await store.get('gold', 0) as number;
    data.battery = await store.get('battery', 3) as number;
    data.guji = await store.get('guji', false) as boolean;
    data.boss = await store.get('boss', false) as boolean;
    data.opened = await store.get('opened', false) as boolean;
    data.watch = await store.get('watch', false) as boolean;
    return data;
  }

  static async clear(context: common.UIAbilityContext): Promise<void> {
    await SaveManager.ensure(context);
    const store: preferences.Preferences | null = SaveManager.store;
    if (store === null) {
      return;
    }
    await store.put('active', false);
    await store.flush();
  }
}
