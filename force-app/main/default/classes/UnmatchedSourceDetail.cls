public class UnmatchedSourceDetail {
    public String srcId;
    public Decimal feeValue;
    public Date arrivalDate;
    public String stripePayoutId;
    public String namedCredential;
    
    public UnmatchedSourceDetail(String srcId, Decimal feeValue, Date arrivalDate, String stripePayoutId, String namedCredential) {
        this.srcId = srcId;
        this.feeValue = feeValue;
        this.arrivalDate = arrivalDate;
        this.stripePayoutId = stripePayoutId;
        this.namedCredential = namedCredential;
    }
}