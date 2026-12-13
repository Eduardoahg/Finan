/// Kind of a credit-card plan stored as a payable loan.
///
/// [extraFinancing]: the bank puts money in one of the user's accounts
/// (disbursement transfer) and the card collects the installments.
/// [installmentPurchase]: something bought in installments; the purchase is
/// one expense from the plan's hidden account on `startOn`, never a
/// disbursement.
enum CardPlanKind { extraFinancing, installmentPurchase }
