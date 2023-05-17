import requests
import json

# URL сервера Flask
url = 'http://localhost:7345/api/start'

# Данные для отправки
data = [0,1]

# Отправка POST-запроса
response = requests.post(url, json=data)

# Печать ответа
print(response.json())