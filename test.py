import json

from flask import Flask, request, jsonify

app = Flask(__name__)

@app.route('/api/endpoint', methods=['POST'])
def process_request():
    data = request.get_json()  # Получение данных из запроса
    print(data)
    bool(data[0])
    uint(data[1])

    response = {'message': 'Success'}
    return jsonify(response)  # Отправка ответа в формате JSON

def bool(a):
    if a:
        print("TRUEEE")
def uint(b):
    print(str(b))

if __name__ == '__main__':
    host = '0.0.0.0'  # Указывает, что приложение должно прослушивать все доступные IP-адреса
    port = 7345  # Порт, на котором будет запущено приложение
    app.run(host=host, port=port)