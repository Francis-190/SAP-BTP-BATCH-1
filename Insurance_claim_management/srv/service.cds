using { claimsure as cl } from '../db/schema';

@requires: ['Investigator', 'Approver']
service Investigation {

    @restrict: [
        { grant: 'READ',               to: ['Investigator', 'Approver'] },
        { grant: ['CREATE', 'UPDATE'], to: 'Investigator' }
    ]
    entity FraudRiskScores as projection on cl.FraudRiskScores;

    @restrict: [
        { grant: 'READ',               to: ['Investigator', 'Approver'] },
        { grant: ['CREATE', 'UPDATE'], to: 'Investigator' }
    ]
    entity Investigations  as projection on cl.Investigations;

    @restrict: [
        { grant: 'READ',               to: ['Investigator', 'Approver'] },
        { grant: ['CREATE', 'UPDATE'], to: 'Approver' }
    ]
    entity Approvals       as projection on cl.Approvals;
}


@requires: ['ClaimsAdjuster', 'Investigator', 'Approver','Admin']
service InsuranceService {

    @restrict: [
        { grant: 'READ',               to: ['ClaimsAdjuster', 'Investigator', 'Approver', 'PayoutManager'] },
        { grant: ['CREATE', 'UPDATE'], to: 'ClaimsAdjuster' }
    ]
    entity Policies       as projection on cl.Policies;

    @restrict: [
        { grant: 'READ',               to: ['ClaimsAdjuster', 'Investigator', 'Approver', 'PayoutManager'] },
        { grant: ['CREATE', 'UPDATE'], to: 'ClaimsAdjuster' }
    ]
    entity Claims         as projection on cl.Claims;

    @restrict: [
        { grant: 'READ',                         to: ['ClaimsAdjuster', 'Investigator', 'Approver'] },
        { grant: ['CREATE', 'UPDATE', 'DELETE'], to: 'ClaimsAdjuster' }
    ]
    entity ClaimDocuments as projection on cl.ClaimDocuments;


    // Policies
    @requires: 'ClaimsAdjuster'
    action   renewPolicy(policyID: UUID)           returns Policies;

    @requires: 'ClaimsAdjuster'
    action   cancelPolicy(policyID: UUID)          returns Policies;

    @requires: ['ClaimsAdjuster', 'Investigator', 'Approver', 'PayoutManager']
    function getPolicyStatus(policyID: UUID)       returns String;

    @requires: ['ClaimsAdjuster', 'Investigator', 'Approver', 'PayoutManager']
    function getPolicyClaimsCount(policyID: UUID)  returns Integer;


    // Claims
    @requires: 'ClaimsAdjuster'
    action   submitClaim(claimID: UUID)            returns Claims;

    @requires: 'ClaimsAdjuster'
    action   moveToPendingApproval(claimID: UUID)  returns Claims;

    @requires: 'Approver'
    action   approveClaim(claimID: UUID)           returns Claims;

    @requires: 'Approver'
    action   rejectClaim(claimID: UUID)            returns Claims;

    @requires: 'Investigator'
    action   rejectFraudClaim(claimID: UUID)       returns Claims;


    // job scheduler
    @requires: 'Approver'
    action   processPendingClaims()                returns ProcessPendingClaimsResult;

    // for AI Agent analysis
    @requires: ['Investigator', 'Approver']
    action   analyzeClaim(claimID: UUID)           returns String;


    type PendingClaimResult {
        claimID       : UUID;
        claimNumber   : String;
        claimedAmount : Decimal(15, 2);
        status        : String;
    }

    type ProcessPendingClaimsResult {
        message               : String;
        pendingApprovalsCount : Integer;
        pendingApprovals      : many PendingClaimResult;
        escalatedCount        : Integer;
    }

    @requires: ['ClaimsAdjuster', 'Investigator', 'Approver', 'PayoutManager']
    function getClaimStatus(claimID: UUID)         returns String;

    @requires: ['ClaimsAdjuster', 'Investigator', 'Approver', 'PayoutManager']
    function getClaimAmount(claimID: UUID)         returns Decimal(15, 2);

    @requires: ['ClaimsAdjuster', 'Investigator', 'Approver']
    function getClaimDocumentsCount(claimID: UUID) returns Integer;


    // ClaimDocuments
    @requires: 'ClaimsAdjuster'
    action   deleteDocument(documentID: UUID)      returns Boolean;

    @requires: ['ClaimsAdjuster', 'Investigator', 'Approver']
    function getDocumentInfo(documentID: UUID)     returns String;
}


@impl: 'srv/payout.js'
@requires: ['PayoutManager', 'Approver', 'Admin']
service PayoutService {

    @restrict: [
        { grant: 'READ',               to: ['PayoutManager', 'Approver'] },
        { grant: ['CREATE', 'UPDATE'], to: 'PayoutManager' }
    ]
    entity Payouts  as projection on cl.Payouts;

    @restrict: [
        { grant: 'READ',                         to: ['PayoutManager', 'Approver', 'Admin'] },
        { grant: ['CREATE', 'UPDATE', 'DELETE'], to: 'Admin' }
    ]
    entity SLARules as projection on cl.SLARules;

    @restrict: [
        { grant: 'READ',               to: ['PayoutManager', 'Approver', 'Admin'] },
        { grant: ['CREATE', 'UPDATE'], to: ['PayoutManager', 'Admin'] }
    ]
    entity AlertLog as projection on cl.AlertLog;


    @requires: 'PayoutManager'
    action   createPayout(claimID: UUID,
                          amount: Decimal(15, 2))  returns Payouts;

    @requires: 'PayoutManager'
    action   processPayout(payoutID: UUID)         returns Payouts;

    @requires: 'PayoutManager'
    action   rejectPayout(payoutID: UUID)          returns Boolean;


    @requires: ['PayoutManager', 'Approver', 'Admin']
    function calculateSLAStatus(claimID: UUID)     returns String;


    @requires: ['PayoutManager', 'Admin']
    action   createAlert(claimID: UUID,
                         recipientID: UUID,
                         alertType: String(40),
                         message: String(500))     returns AlertLog;

    @requires: ['PayoutManager', 'Approver', 'Admin']
    action   markAsRead(alertID: UUID)             returns AlertLog;
}