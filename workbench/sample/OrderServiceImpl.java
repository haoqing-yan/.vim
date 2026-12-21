class OrderServiceImpl implements OrderService {
 private PaymentService pay;
 public void place(){ this.pay.charge(); /* pay.fake(); */ }
}