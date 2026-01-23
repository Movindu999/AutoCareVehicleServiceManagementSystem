let waitingQueue = new LinkedList();

let serviceSlots = [
    { slotNumber: 1, occupied: false, vehicle: null },
    { slotNumber: 2, occupied: false, vehicle: null },
    { slotNumber: 3, occupied: false, vehicle: null }
];

//Loading old data from localStorage and initializing UI
document.addEventListener('DOMContentLoaded', function() 
{
    loadFromLocalStorage();
    updateUI();
    
    document.getElementById('serviceForm').addEventListener('submit', handleFormSubmit);
    
    document.getElementById('editForm').addEventListener('submit', updateVehicleDetails);
    
    document.getElementById('searchInput').addEventListener('keypress', function(e) 
    {
        if (e.key === 'Enter') 
        {
            searchVehicle();
        }
    });
    //Clicking outside the modal closes it
    document.getElementById('editModal').addEventListener('click', function(e) 
    {
        if (e.target === this) {
            closeEditModal();
        }
    });
});

let vehicleBeingEdited = null; //Temporary store vehicle when editing

function openEditModal(vehicleNumber) 
{
    let temp = waitingQueue.head;
    while (temp !== null) 
    {
        if (temp.data.vehicleNumber === vehicleNumber) 
        {
            vehicleBeingEdited = temp.data;

            //Assign old values to the form 
            document.getElementById('editVehicleNumber').value = vehicleBeingEdited.vehicleNumber;
            document.getElementById('editOwnerName').value = vehicleBeingEdited.ownerName;
            document.getElementById('editVehicleType').value = vehicleBeingEdited.vehicleType;
            document.getElementById('editServiceType').value = vehicleBeingEdited.serviceType;
            
            const modal = document.getElementById('editModal');
            modal.classList.add('show');
            
            document.getElementById('editOwnerName').focus();
            return;
        }
        temp = temp.next;
    }
    
    alert('Vehicle not found in queue');
}

function closeEditModal() 
{
    const modal = document.getElementById('editModal');
    modal.classList.remove('show');
    vehicleBeingEdited = null;
    document.getElementById('editForm').reset();
}

function updateVehicleDetails(e) 
{
    e.preventDefault(); //Stop form refresh
    
    if (!vehicleBeingEdited) 
    {
        alert('No vehicle selected for editing');
        return;
    }
    
    const newOwnerName = document.getElementById('editOwnerName').value.trim();
    const newVehicleType = document.getElementById('editVehicleType').value;
    const newServiceType = document.getElementById('editServiceType').value;
    
    if (!newOwnerName) 
    {
        alert('Owner name cannot be empty');
        return;
    }
    
    if (!newVehicleType) 
    {
        alert('Please select a vehicle type');
        return;
    }
    
    if (!newServiceType) 
    {
        alert('Please select a service type');
        return;
    }
    
    let temp = waitingQueue.head;
    while (temp !== null) 
    {
        if (temp.data.vehicleNumber === vehicleBeingEdited.vehicleNumber) 
        {
            temp.data.ownerName = newOwnerName;
            temp.data.vehicleType = newVehicleType;
            temp.data.serviceType = newServiceType;
            
            console.log('Vehicle updated:', vehicleBeingEdited.vehicleNumber);
            alert(`Vehicle ${vehicleBeingEdited.vehicleNumber} details updated successfully!`);
            
            saveToLocalStorage();
            updateUI();
            
            closeEditModal();
            return;
        }
        temp = temp.next;
    }
    
    alert('Vehicle not found in queue');
}

function searchVehicle() 
{
    const searchInput = document.getElementById('searchInput');
    const searchTerm = searchInput.value.trim().toUpperCase();
    const searchResults = document.getElementById('searchResults');
    
    if (!searchTerm) 
    {
        alert('Please enter a vehicle number to search');
        return;
    }
    
    let results = [];
    
    serviceSlots.forEach((slot, index) => {
        if (slot.vehicle && slot.vehicle.vehicleNumber.toUpperCase() === searchTerm) {
            results.push({
                type: 'service-slot',
                slotNumber: index + 1,
                vehicle: slot.vehicle,
                location: `Service Slot ${index + 1}`
            });
        }
    });
    
    let temp = waitingQueue.head;
    let position = 1;
    while (temp !== null) {
        if (temp.data.vehicleNumber.toUpperCase() === searchTerm) {
            results.push({
                type: 'waiting-queue',
                position: position,
                vehicle: temp.data,
                location: `Waiting Queue - Position #${position}`
            });
        }
        temp = temp.next;
        position++;
    }
    
    displaySearchResults(results, searchTerm);
}

function displaySearchResults(results, searchTerm) {
    const searchResults = document.getElementById('searchResults');
    
    if (results.length === 0) {
        searchResults.style.display = 'block';
        searchResults.innerHTML = `
            <p class="search-no-results">
                ❌ No vehicle found with number: <strong>${searchTerm}</strong>
            </p>
        `;
        return;
    }
    
    let html = `<h3 style="color: #0f5460; margin-bottom: 15px; font-size: 1.1em;">
        ✅ Found ${results.length} match${results.length > 1 ? 'es' : ''}
    </h3>`;
    
    results.forEach(result => {
        const vehicle = result.vehicle;
        const emergencyClass = vehicle.isEmergency ? 'emergency' : '';
        const emergencyBadge = vehicle.isEmergency ? '<span class="emergency-badge">⚠️ EMERGENCY</span>' : '';
        const resultClass = result.type === 'service-slot' ? 'service-slot' : 'waiting-queue';
        
        html += `
            <div class="search-result-item ${resultClass} ${emergencyClass}">
                <h4>🚗 ${vehicle.vehicleNumber}</h4>
                <p><strong>Owner:</strong> ${vehicle.ownerName}</p>
                <p><strong>Vehicle Type:</strong> ${vehicle.vehicleType}</p>
                <p><strong>Service:</strong> ${vehicle.serviceType}</p>
                <p><strong>Time:</strong> ${vehicle.timestamp}</p>
                ${emergencyBadge}
                <span class="search-result-location">
                    ${result.type === 'service-slot' ? '🔧 Service Slot ' + result.slotNumber : '⏳ Waiting Queue #' + result.position}
                </span>
            </div>
        `;
    });
    
    searchResults.innerHTML = html;
    searchResults.style.display = 'block';
}

function clearSearch() {
    document.getElementById('searchInput').value = '';
    document.getElementById('searchResults').style.display = 'none';
    document.getElementById('searchInput').focus();
}
function handleFormSubmit(e) {
    e.preventDefault(); // Stop form refresh
    
    const vehicleNumber = document.getElementById('vehicleNumber').value.trim();
    const ownerName = document.getElementById('ownerName').value.trim();
    const vehicleType = document.getElementById('vehicleType').value;
    const serviceType = document.getElementById('serviceType').value;
    const isEmergency = document.getElementById('emergencyService').checked;
    
    const vehicle = {
        vehicleNumber,
        ownerName,
        vehicleType,
        serviceType,
        isEmergency,
        timestamp: new Date().toLocaleString()
    };
    
    const assigned = assignToSlot(vehicle);
    
    if (!assigned) 
    {
        addToWaitingQueue(vehicle);
        alert(`All service slots are occupied!\n${vehicleNumber} added to waiting queue.`);
    } 
    else 
    {
        alert(`${vehicleNumber} assigned to Slot ${assigned}!`);
    }
    
    document.getElementById('serviceForm').reset();
    
    saveToLocalStorage();
    updateUI();
}

function assignToSlot(vehicle) {
    for (let i = 0; i < serviceSlots.length; i++) {
        if (serviceSlots[i].occupied === false) {
            serviceSlots[i].occupied = true;
            serviceSlots[i].vehicle = vehicle;
            return i + 1;
        }
    }
    
    return null;
}

function addToWaitingQueue(vehicle) 
{
    if (vehicle.isEmergency) 
    {
        waitingQueue.insertAtHead(vehicle);
    } 
    else 
    {
        waitingQueue.insertAtTail(vehicle);
    }
}

function deleteFromQueue(vehicleNumber) {
    if (confirm(`Are you sure you want to delete ${vehicleNumber} from the waiting queue?`)) {
        const removedVehicle = waitingQueue.removeByVehicleNumber(vehicleNumber);
        
        if (removedVehicle) {
            alert(`${vehicleNumber} has been removed from the waiting queue!`);
            saveToLocalStorage();
            updateUI();
        } else {
            alert(`Vehicle ${vehicleNumber} not found in queue!`);
        }
    }
}

function completeService(slotNumber) {
    const slotIndex = slotNumber - 1;
    
    if (!serviceSlots[slotIndex].occupied) {
        alert('This slot is already free!');
        return;
    }
    
    const completedVehicle = serviceSlots[slotIndex].vehicle;
    
    serviceSlots[slotIndex].occupied = false;
    serviceSlots[slotIndex].vehicle = null;
    
    alert(`Service completed for ${completedVehicle.vehicleNumber}!`);
    
    if (!waitingQueue.isEmpty()) {
        const nextVehicle = waitingQueue.removeFromHead();
        serviceSlots[slotIndex].occupied = true;
        serviceSlots[slotIndex].vehicle = nextVehicle;
        
        alert(`${nextVehicle.vehicleNumber} moved from waiting queue to Slot ${slotNumber}!`);
    }
    
    saveToLocalStorage();
    updateUI();
}

function updateUI() {
    updateSlotsDisplay();
    updateQueueDisplay();
    updateLinkedListVisualization();
}

function updateSlotsDisplay() {
    serviceSlots.forEach((slot, index) => {
        const slotCard = document.getElementById(`slot${index + 1}`);
        const statusDiv = slotCard.querySelector('.slot-status');
        const detailsDiv = slotCard.querySelector('.slot-details');
        const completeBtn = slotCard.querySelector('.btn-complete');
        
        if (slot.occupied) {
            slotCard.classList.add('occupied');
            slotCard.classList.remove('free');
            statusDiv.textContent = '● OCCUPIED';
            
            const vehicle = slot.vehicle;
            detailsDiv.innerHTML = `
                <p><strong>Vehicle:</strong> ${vehicle.vehicleNumber}</p>
                <p><strong>Owner:</strong> ${vehicle.ownerName}</p>
                <p><strong>Type:</strong> ${vehicle.vehicleType}</p>
                <p><strong>Service:</strong> ${vehicle.serviceType}</p>
                <p><strong>Time:</strong> ${vehicle.timestamp}</p>
                ${vehicle.isEmergency ? '<span class="emergency-badge">⚠️ EMERGENCY</span>' : ''}
            `;
            completeBtn.style.display = 'block';
        } else {
            slotCard.classList.add('free');
            slotCard.classList.remove('occupied');
            statusDiv.textContent = '● FREE';
            detailsDiv.innerHTML = '';
            completeBtn.style.display = 'none';
        }
    });
}

function updateQueueDisplay() {
    const queueDiv = document.getElementById('queueVisualization');
    const queueCountDiv = document.getElementById('queueCount');
    
    const vehicles = waitingQueue.display();
    
    queueCountDiv.textContent = vehicles.length;
    
    if (vehicles.length === 0) {
        queueDiv.innerHTML = '<p class="empty-message">No vehicles in waiting queue</p>';
        return;
    }
    
    let html = '';
    vehicles.forEach((vehicle, index) => {
        const emergencyClass = vehicle.isEmergency ? 'emergency' : '';
        const emergencyBadge = vehicle.isEmergency ? '<span class="emergency-badge">⚠️ EMERGENCY</span>' : '';
        html += `
            <div class="queue-item ${emergencyClass}">
                <div class="queue-info">
                    <p><strong>${vehicle.vehicleNumber}</strong> - ${vehicle.ownerName}</p>
                    <p>Vehicle: ${vehicle.vehicleType} | Service: ${vehicle.serviceType}</p>
                    ${emergencyBadge}
                </div>
                <div class="queue-actions">
                    <div class="queue-position">#${index + 1}</div>
                    <button class="btn-edit" onclick="openEditModal('${vehicle.vehicleNumber}')">✏️ Edit</button>
                    <button class="btn-delete" onclick="deleteFromQueue('${vehicle.vehicleNumber}')">Delete</button>
                </div>
            </div>
        `;
    });
    
    queueDiv.innerHTML = html;
}

function updateLinkedListVisualization() {
    const structureDiv = document.getElementById('linkedListStructure');
    if (!structureDiv) {
        return;
    }
    
    if (waitingQueue.isEmpty()) {
        structureDiv.innerHTML = '<p class="empty-message">Queue is empty (HEAD → NULL)</p>';
        return;
    }
    
    let html = '<div style="display: flex; align-items: center; flex-wrap: wrap;">';
    html += '<strong style="margin-right: 15px; color: #0f5460; font-size: 1.1em;">HEAD →</strong>';
    
    let temp = waitingQueue.head;
    let nodeCount = 0;
    
    while (temp !== null) {
        const emergencyClass = temp.data.isEmergency ? 'emergency' : '';
        const emergencyLabel = temp.data.isEmergency ? '⚠️ EMERGENCY' : '📋 Normal';
        html += `
            <div class="node-box">
                <div class="node ${emergencyClass}">
                    <strong>${temp.data.vehicleNumber}</strong>
                    <p>${temp.data.serviceType}</p>
                    <p style="font-size: 0.85em; opacity: 0.9;">${emergencyLabel}</p>
                </div>
                ${temp.next !== null ? '<span class="arrow">→</span>' : ''}
            </div>
        `;
        temp = temp.next;
        nodeCount++;
    }
    
    html += '<span class="null-pointer">→ NULL</span>';
    html += '</div>';
    html += `<div class="structure-info">
        <p>📍 <strong>Total Nodes:</strong> <span>${nodeCount}</span> | <strong>Queue Size:</strong> <span>${waitingQueue.size()}</span></p>
        <p style="font-size: 0.85em; margin-top: 8px; color: #666;">Emergency vehicles are inserted at HEAD (priority) | Normal vehicles at TAIL (FIFO order)</p>
    </div>`;
    
    structureDiv.innerHTML = html;
}

function saveToLocalStorage() {
    localStorage.setItem('serviceSlots', JSON.stringify(serviceSlots));
    
    const queueArray = waitingQueue.display();
    localStorage.setItem('waitingQueue', JSON.stringify(queueArray));
}

function loadFromLocalStorage() {
    const savedSlots = localStorage.getItem('serviceSlots');
    if (savedSlots) {
        serviceSlots = JSON.parse(savedSlots);
    }
    
    const savedQueue = localStorage.getItem('waitingQueue');
    if (savedQueue) {
        const queueArray = JSON.parse(savedQueue);
        
        waitingQueue = new LinkedList();
        queueArray.forEach(vehicle => {
            waitingQueue.insertAtTail(vehicle);
        });
    }
}

function clearAllData() {
    if (confirm('Are you sure you want to clear all data?')) {
        waitingQueue = new LinkedList();
        serviceSlots.forEach(slot => {
            slot.occupied = false;
            slot.vehicle = null;
        });
        localStorage.clear();
        updateUI();
        alert('All data cleared!');
    }
}

window.completeService = completeService;
window.clearAllData = clearAllData;
window.searchVehicle = searchVehicle;
window.clearSearch = clearSearch;
window.deleteFromQueue = deleteFromQueue;
window.openEditModal = openEditModal;
window.closeEditModal = closeEditModal;
window.updateVehicleDetails = updateVehicleDetails;
