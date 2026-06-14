const fs = require('fs');
const path = require('path');

class CardLoader {
  static instance;
  cards = new Map();
  gameConfig = null;
  initialized = false;

  static getInstance() {
    if (!CardLoader.instance) {
      CardLoader.instance = new CardLoader();
    }
    return CardLoader.instance;
  }

  loadCards() {
    if (this.initialized) return;

    try {
      const jsonStr = fs.readFileSync(path.join(__dirname, '../cards.json'), 'utf8');
      const data = JSON.parse(jsonStr);

      this.gameConfig = data.gameConfig;
      data.cards.forEach(card => {
        this.cards.set(card.id, { ...card, type: card.type || 'unit' });
      });

      this.initialized = true;
      console.log('卡牌配置加载成功，共加载', this.cards.size, '张卡牌');
    } catch (e) {
      console.error('卡牌配置加载失败:', e);
    }
  }

  getCard(id) {
    return this.cards.get(id);
  }

  getAllCards() {
    return Array.from(this.cards.values());
  }

  getGameConfig() {
    if (!this.gameConfig) {
      throw new Error('游戏配置未加载');
    }
    return this.gameConfig;
  }
}

module.exports = { CardLoader };