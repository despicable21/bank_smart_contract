// SPDX-License-Identifier: MIT

pragma solidity >=0.8.1 <0.9.0;

contract bank{
    ///1. регистрация клиентов/первый депозит +
    //2. проверка баланса на смарт-контракте для клиента +
    //3. проверка баланса всего смарт-контракта +
    //4. вывод для клиента +

    //задание лабораторной:
    //4. вывод для владельца контракта
    //5. выдача VIP статуса
    //6. начисление процентов
    //7. оплата за услуги


    address public owner;

    enum Statuses{VIP,General}

    struct Customer{
        string name;
        uint customerBalance;
        Statuses status;
        uint registrationTime;
        uint lastDepositTime;
    }

    mapping(address=>Customer) public customers;

    // Переменные для процентов и услуг
    uint public interestRate = 5; // 5% годовых
    uint public serviceFee = 0.001 ether; // Комиссия за услуги
    uint public constant YEAR_IN_SECONDS = 31536000; // 365 дней в секундах

    constructor(){
        owner=msg.sender;
    }

    function registration(string memory _name) external{
        require(customers[msg.sender].registrationTime==0,"Already registrated!");
        customers[msg.sender]=Customer(_name,0,Statuses.General,block.timestamp,0);
    }   

    function deposit() external payable {
        require(customers[msg.sender].registrationTime>0,"You are not registered");
        customers[msg.sender].customerBalance+=msg.value;
        customers[msg.sender].lastDepositTime = block.timestamp;
    }

    function customerBalance() external view returns(uint){
        return customers[msg.sender].customerBalance;
    }

    function balanceSC() external view returns(uint){
        return address(this).balance;
    }

    function withdrawal(uint _value, address _to) external {
        require(customers[msg.sender].registrationTime>0,"You are not registered!");
        require(customers[msg.sender].customerBalance>=_value,"Insufficient money!");
        require(_value>0,"Incorrect value!");
        customers[msg.sender].customerBalance-=_value;
        payable(_to).transfer(_value);
    }

    // 4. Вывод для владельца контракта
    function ownerWithdrawal(uint _value, address _to) external {
        require(msg.sender == owner, "Only owner can withdraw!");
        require(address(this).balance >= _value, "Insufficient contract balance!");
        require(_value > 0, "Incorrect value!");
        payable(_to).transfer(_value);
    }

    // 5. Выдача VIP статуса
    function grantVIPStatus(address _customer) external {
        require(msg.sender == owner, "Only owner can grant VIP status!");
        require(customers[_customer].registrationTime > 0, "Customer is not registered!");
        require(customers[_customer].status == Statuses.General, "Customer already has VIP status!");
        customers[_customer].status = Statuses.VIP;
    }

    // 6. Начисление процентов
    function calculateInterest(address _customer) public view returns(uint) {
        require(customers[_customer].registrationTime > 0, "Customer is not registered!");
        
        if (customers[_customer].status != Statuses.VIP) {
            return 0; // Только VIP клиенты получают проценты
        }
        
        uint timePassed = block.timestamp - customers[_customer].lastDepositTime;
        if (timePassed == 0 || customers[_customer].customerBalance == 0) {
            return 0;
        }
        
        // Простые проценты: сумма * процент * время / год
        uint interest = (customers[_customer].customerBalance * interestRate * timePassed) / (100 * YEAR_IN_SECONDS);
        return interest;
    }

    function accrueInterest(address _customer) external {
        require(msg.sender == owner, "Only owner can accrue interest!");
        require(customers[_customer].registrationTime > 0, "Customer is not registered!");
        require(customers[_customer].status == Statuses.VIP, "Only VIP customers get interest!");
        
        uint interest = calculateInterest(_customer);
        if (interest > 0) {
            customers[_customer].customerBalance += interest;
            customers[_customer].lastDepositTime = block.timestamp; // Обновляем время для следующего начисления
        }
    }

    // 7. Оплата за услуги
    function payForService(uint _serviceId) external {
        require(customers[msg.sender].registrationTime > 0, "You are not registered!");
        require(customers[msg.sender].customerBalance >= serviceFee, "Insufficient balance for service fee!");
        
        customers[msg.sender].customerBalance -= serviceFee;
        // Здесь можно добавить логику для обработки конкретной услуги по _serviceId
        // Например, сохранить информацию о платеже в mapping
    }

    // Дополнительная функция для изменения комиссии за услуги (только для владельца)
    function setServiceFee(uint _newFee) external {
        require(msg.sender == owner, "Only owner can set service fee!");
        serviceFee = _newFee;
    }

    // Дополнительная функция для изменения процентной ставки (только для владельца)
    function setInterestRate(uint _newRate) external {
        require(msg.sender == owner, "Only owner can set interest rate!");
        require(_newRate <= 100, "Interest rate cannot exceed 100%");
        interestRate = _newRate;
    }
}

