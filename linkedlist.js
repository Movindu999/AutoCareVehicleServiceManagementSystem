
class LinkedList 
{
    
    constructor() 
    {
        this.head = null;      
    }

    //Emergency vehicles
    insertAtHead(data) 
    {
        const newNode = new Node(data);
        
        if (this.head === null) 
        {
            this.head = newNode;
        } 
        else 
        {
            newNode.next = this.head;
            this.head = newNode;
        }
        console.log("Inserted at HEAD (Emergency):", data.vehicleNumber);
    }

    insertAtTail(data) 
    {
        const newNode = new Node(data);
        
        if (this.head === null) 
        {
            this.head = newNode;
        } 
        else 
        {
            let temp = this.head;
            while (temp.next !== null) 
            {
                temp = temp.next;
            }
            temp.next = newNode;
        }
        console.log("Inserted at TAIL (Normal):", data.vehicleNumber);
    }

    removeFromHead() 
    {
        if (this.head === null) 
        {
            console.log("LinkedList is Empty - Cannot remove");
            return null;
        }

        const removedData = this.head.data;
        
        this.head = this.head.next;
        
        console.log("Removed from HEAD:", removedData.vehicleNumber);
        return removedData;
    }

    display() 
    {
        const vehicles = [];
        
        let temp = this.head;
        while (temp !== null) 
        {
            vehicles.push(temp.data);
            temp = temp.next;
        }
        
        return vehicles;
    }

    //Check if the queue is empty
    isEmpty() 
    {
        return this.head === null;
    }

    //Get the size of the linked list
    size() 
    {
        let count = 0;
        let temp = this.head;
        
        while (temp !== null) 
        {
            count++;
            temp = temp.next;
        }
        
        return count;
    }

    removeByVehicleNumber(vehicleNumber) 
    {
        if (this.head === null) 
        {
            console.log("LinkedList is Empty - Cannot remove");
            return null;
        }
        //If vehicle is at HEAD
        if (this.head.data.vehicleNumber === vehicleNumber) 
        {
            const removedData = this.head.data;
            this.head = this.head.next;
            console.log("Removed from HEAD:", vehicleNumber);
            return removedData;
        }
        //Search middle or end
        let temp = this.head;
        while (temp !== null && temp.next !== null) 
        {
            if (temp.next.data.vehicleNumber === vehicleNumber) 
            {
                const removedData = temp.next.data;
                temp.next = temp.next.next;
                console.log("Removed from queue:", vehicleNumber);
                return removedData;
            }
            temp = temp.next;
        }

        console.log("Vehicle not found in queue:", vehicleNumber);
        return null;
    }

    print() 
    {
        if (this.head === null) 
        {
            console.log("LinkedList is Empty");
            return;
        }
        
        let output = "HEAD → ";
        let temp = this.head;
        
        while (temp !== null) 
        {
            output += `[${temp.data.vehicleNumber}] → `;
            temp = temp.next;
        }
        
        output += "NULL";
        console.log(output);
    }
}
