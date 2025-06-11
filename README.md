# 🚀 Руководство по деплою AuctionApplication

Этот проект поддерживает два способа деплоя:
1. **Деплой через приватные ключи** (традиционный способ)
2. **Деплой через Ledger** (аппаратный кошелек)

## 📋 Предварительная настройка

### 1. Установка зависимостей
```bash
npm install
```

### 2. Настройка параметров деплоя
Отредактируйте файл `deployment-args.js`:
```javascript
module.exports = {
  nodeConsensus: "0x...", // Адрес консенсуса узлов
  cellframeToken: {
    ethereum: "0x26c8afbbfe1ebaca03c2bb082e69d0476bffe099",
    bsc: "0xd98438889Ae7364c7E2A3540547Fad042FB24642",
    bscTestnet: "0x0000000000000000000000000000000000000000" // Замените на реальный адрес
  }
};
```

## 🔐 Способ 1: Деплой через приватные ключи

### Настройка переменных окружения
Создайте файл `.env`:
```bash
# Приватный ключ для деплоя
PRIVATE_KEY=your_private_key_here

# RPC URLs (опционально)
ETHEREUM_RPC_URL=https://eth-mainnet.g.alchemy.com/v2/YOUR_API_KEY
BSC_RPC_URL=https://bsc-dataseed1.binance.org/
BSC_TESTNET_RPC_URL=https://data-seed-prebsc-1-s1.binance.org:8545/

# API ключи для верификации
ETHERSCAN_API_KEY=your_etherscan_api_key
BSCSCAN_API_KEY=your_bscscan_api_key
```

### Команды для деплоя
```bash
# Ethereum Mainnet
npx hardhat run scripts/deploy.js --network ethereum

# BSC Mainnet
npx hardhat run scripts/deploy.js --network bsc

# BSC Testnet
npx hardhat run scripts/deploy.js --network bscTestnet
```

## 🔐 Способ 2: Деплой через Ledger

### Настройка Ledger адресов
1. Подключите Ledger к компьютеру
2. Откройте Ethereum приложение на Ledger
3. Получите адрес(а) с Ledger
4. Добавьте адреса в `hardhat.config.js`:

```javascript
networks: {
  ethereum: {
    // ... другие настройки
    ledgerAccounts: [
      "0xa809931e3b38059adae9bc5455bc567d0509ab92", // Ваш адрес с Ledger
      "0xda6a52afdae5ff66aa786da68754a227331f56e3", // Дополнительные адреса
    ],
  },
  // ... аналогично для других сетей
}
```

### Подготовка Ledger
1. ✅ Подключите Ledger через USB
2. ✅ Разблокируйте Ledger с помощью PIN
3. ✅ Откройте приложение Ethereum на Ledger
4. ✅ Включите **Blind Signing** в настройках Ethereum приложения
5. ✅ Закройте все другие кошельки (MetaMask, etc.)
6. ✅ Убедитесь что на аккаунте достаточно ETH/BNB для газа

### Команды для деплоя через Ledger
```bash
# Ethereum Mainnet
npx hardhat run scripts/deploy-ledger.js --network ethereum

# BSC Mainnet
npx hardhat run scripts/deploy-ledger.js --network bsc

# BSC Testnet
npx hardhat run scripts/deploy-ledger.js --network bscTestnet
```

## 📋 Чек-лист перед деплоем

### Общие требования
- [ ] Установлены все зависимости (`npm install`)
- [ ] Настроен файл `deployment-args.js`
- [ ] Контракт скомпилирован (`npx hardhat compile`)
- [ ] Достаточно средств на аккаунте для газа

### Для приватных ключей
- [ ] Создан файл `.env` с `PRIVATE_KEY`
- [ ] Настроены RPC URLs (опционально)
- [ ] Настроены API ключи для верификации

### Для Ledger
- [ ] Установлен плагин `@nomicfoundation/hardhat-ledger`
- [ ] Настроены `ledgerAccounts` в `hardhat.config.js`
- [ ] Ledger подключен и разблокирован
- [ ] Открыто приложение Ethereum на Ledger
- [ ] Включен Blind Signing
- [ ] Закрыты другие кошельки

## 🔧 Решение проблем

### Общие ошибки
- **Insufficient funds**: Пополните аккаунт ETH/BNB
- **Nonce too low/high**: Дождитесь подтверждения предыдущих транзакций
- **Gas limit exceeded**: Увеличьте лимит газа в конфигурации

### Ошибки Ledger
- **Transport error**: Проверьте USB соединение
- **Rejected by user**: Подтвердите транзакцию на Ledger
- **Blind signing**: Включите Blind Signing в настройках Ethereum приложения
- **App not found**: Откройте приложение Ethereum на Ledger

## 📊 После деплоя

1. **Сохраните** адрес контракта и хеш транзакции
2. **Проверьте** деплой в блокчейн эксплорере
3. **Протестируйте** функциональность контракта
4. **Верифицируйте** контракт в эксплорере (автоматически)

## 🔗 Полезные ссылки

- [Hardhat Documentation](https://hardhat.org/)
- [Hardhat Ledger Plugin](https://hardhat.org/hardhat-runner/plugins/nomicfoundation-hardhat-ledger)
- [Etherscan](https://etherscan.io/)
- [BSCScan](https://bscscan.com/)
- [Ledger Support](https://support.ledger.com/) 