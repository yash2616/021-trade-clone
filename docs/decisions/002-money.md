# 002 · Accounting in paise

**Decision** — Store integer paise and whole shares. A holding carries its total remaining cost. The displayed average is rounded half-up and is never fed back into the book. For a partial exit allocate the sold fraction of cost, round once and subtract that allocation. A full exit clears the remaining book value.

For example, buying one share at ₹1.01 and one at ₹1.02 costs ₹2.03. Selling one allocates ₹1.02 and leaves ₹1.01. Using the displayed average for both shares would invent a paise. Percentages use integer basis points. Intermediate ratio products use BigInt.

**Trade-off** — Individual partially sold lots can differ by a paise. Total allocated plus remaining cost always equals the original amount. The portfolio reports unrealized returns on open positions and aggregates amounts before calculating the percentage.
