import { CardData, GameConfig } from '../model/CardData';
import { AttackConfig } from '../model/AttackStyle';
import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS'; // ✅ 官方正确导入路径

// 显式接口定义（无 any/unknown）
interface CardJsonData {
  id: string;
  name: string;
  cost: number;
  type?: 'unit' | 'trap' | 'spell';
  damage?: number;
  health?: number;
  range?: number;
  speed?: number;
  attackSpeed?: number;
  targetType?: 'ground' | 'air' | 'both' | 'building';
  color: string;
  icon?: string;
  chargeBonus?: number;
  aoeRadius?: number;
  radius?: number;
  duration?: number;
  slowEffect?: number;
  slowDuration?: number;
  isFlying?: boolean;
  attackConfig?: AttackConfig;
  skillCooldown?: number;
  skillDamage?: number;
  skillRadius?: number;
}

interface CardRawData {
  gameConfig: GameConfig;
  cards: CardJsonData[];
}

export class CardLoader {
  private static instance: CardLoader;
  private cards: Map<string, CardData> = new Map();
  private gameConfig: GameConfig | null = null;
  private initialized: boolean = false;
  private appContext: common.Context | null = null;


  private constructor() {}

  static getInstance(): CardLoader {
    if (!CardLoader.instance) {
      CardLoader.instance = new CardLoader();
    }
    return CardLoader.instance;
  }

  setContext(context: common.Context): void {
    this.appContext = context;
  }

  async loadCards(): Promise<void> {
    if (this.initialized) return;
    if (!this.appContext) {
      console.error('卡牌加载失败: 未设置context，请先调用 setContext()');
      return;
    }

    try {
      // 1. 获取二进制数据（Uint8Array）
      const rawFile: Uint8Array = await this.appContext.resourceManager.getRawFileContent('cards.json');

      // 2. 手动UTF-8解码，避免预览器TextDecoder mock失效
      const jsonStr: string = this.decodeUtf8(rawFile);

      // 3. 解析JSON并显式类型断言
      const data: CardRawData = JSON.parse(jsonStr) as CardRawData;

      this.gameConfig = data.gameConfig;
      for (const card of data.cards) {
        // ✅ 手动赋值所有属性，无展开运算符，100%匹配CardData
        const cardData: CardData = {
          id: card.id,
          name: card.name,
          cost: card.cost,
          type: card.type || 'unit',
          color: card.color,
          icon: card.icon,
          damage: card.damage ?? 0,
          health: card.health ?? 0,
          range: card.range ?? 1,
          speed: card.speed ?? 0,
          attackSpeed: card.attackSpeed ?? 0,
          targetType: card.targetType ?? 'ground',
          chargeBonus: card.chargeBonus,
          aoeRadius: card.aoeRadius,
          radius: card.radius,
          duration: card.duration,
          slowEffect: card.slowEffect,
          slowDuration: card.slowDuration,
          isFlying: card.isFlying,
          attackConfig: card.attackConfig,
          skillCooldown: card.skillCooldown,
          skillDamage: card.skillDamage,
          skillRadius: card.skillRadius
        };
        this.cards.set(card.id, cardData);
      }

      this.initialized = true;
      console.log('卡牌配置加载成功，共加载', this.cards.size, '张卡牌');
    } catch (e) { // ✅ 移除catch中的类型标注（ArkTS禁止）
      // ✅ 标准错误处理，无 any/unknown
      const errorMessage: string = e instanceof Error ? e.message : '未知加载错误';
      console.error('卡牌配置加载失败:', errorMessage);
    }
  }

  getCard(id: string): CardData | undefined {
    return this.cards.get(id);
  }

  getAllCards(): CardData[] {
    const result: CardData[] = [];
    for (const card of this.cards.values()) {
      result.push(card);
    }
    return result;
  }

  getGameConfig(): GameConfig {
    if (!this.gameConfig) {
      throw new Error('游戏配置未加载');
    }
    return this.gameConfig;
  }

  private decodeUtf8(bytes: Uint8Array): string {
    let result: string = '';
    let i: number = 0;
    while (i < bytes.length) {
      const b1: number = bytes[i++];
      if (b1 < 0x80) {
        // 单字节 (ASCII)
        result += String.fromCharCode(b1);
      } else if ((b1 & 0xE0) === 0xC0) {
        // 双字节序列
        const b2: number = bytes[i++];
        result += String.fromCharCode(((b1 & 0x1F) << 6) | (b2 & 0x3F));
      } else if ((b1 & 0xF0) === 0xE0) {
        // 三字节序列 (中文等)
        const b2: number = bytes[i++];
        const b3: number = bytes[i++];
        result += String.fromCharCode(((b1 & 0x0F) << 12) | ((b2 & 0x3F) << 6) | (b3 & 0x3F));
      } else if ((b1 & 0xF8) === 0xF0) {
        // 四字节序列 (emoji等)
        const b2: number = bytes[i++];
        const b3: number = bytes[i++];
        const b4: number = bytes[i++];
        const cp: number = ((b1 & 0x07) << 18) | ((b2 & 0x3F) << 12) | ((b3 & 0x3F) << 6) | (b4 & 0x3F);
        const high: number = ((cp - 0x10000) >>> 10) + 0xD800;
        const low: number = ((cp - 0x10000) & 0x3FF) + 0xDC00;
        result += String.fromCharCode(high, low);
      }
    }
    return result;
  }
}