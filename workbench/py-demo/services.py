class PaymentService:
    def charge(self):
        return 'PY_RUN_OK'

class OrderService:
    def __init__(self):
        self.payment = PaymentService()

    def place(self):
        # self.payment.fake()
        return self.payment.charge()
