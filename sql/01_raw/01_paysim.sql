CREATE TABLE IF NOT EXISTS raw.paysim (
    step integer, -- 1 step = 1 hour; 1..743 = 31 days
    type text, -- CASH_IN, CASH_OUT, DEBIT, PAYMENT, TRANSFER
    amount numeric(14, 2), -- numeric, never float, for money
    name_orig text, -- sender id, e.g. C1231006815
    oldbalance_org numeric(14, 2),
    newbalance_orig numeric(14, 2),
    name_dest text, -- receiver id; M... = merchant, C... = customer
    oldbalance_dest numeric(14, 2),
    newbalance_dest numeric(14, 2),
    is_fraud smallint, -- label: 0/1
    is_flagged_fraud smallint
);
