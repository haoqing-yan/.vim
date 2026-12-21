from services import OrderService as Orders

def checkout():
    service = Orders()
    return service.place()

if __name__ == '__main__':
    print(checkout())
