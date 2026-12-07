using { claimsure as db } from '../db/schema';

@requires: 'authenticated-user'
service MainService {

    @restrict: [
        { grant: 'READ',                         to: ['ClaimsAdjuster', 'Investigator', 'Approver', 'Admin'] },
        { grant: ['CREATE', 'UPDATE', 'DELETE'], to: ['ClaimsAdjuster', 'Admin'] }
    ]
    entity Customers as projection on db.Customers;

    @restrict: [
        { grant: 'READ',                         to: 'authenticated-user' },
        { grant: ['CREATE', 'UPDATE', 'DELETE'], to: 'Admin' }
    ]
    entity ClaimTypes as projection on db.ClaimTypes;

    @restrict: [
        { grant: 'READ',                         to: ['Approver', 'Admin'] },
        { grant: ['CREATE', 'UPDATE', 'DELETE'], to: 'Admin' }
    ]
    entity Employees as projection on db.Employees;


    @requires: 'Admin'
    action changeEmployeeStatus(
        employeeId : UUID,
        active : Boolean
    ) returns Boolean;

    @requires: 'Admin'
    action changeClaimTypeStatus(
        claimTypeId : UUID,
        active : Boolean
    ) returns Boolean;

    @requires: ['Approver', 'Admin']
    function getActiveEmployeesByRole(
        role : String(30)
    ) returns many Employees;
}