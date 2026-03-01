# ==============================================================================
# MERGESORT IMPLEMENTATION IN MIPS ASSEMBLY
#
# Description:
# This program dynamically allocates an array based on user input, populates it
# with user-provided integers, sorts the array using the Mergesort algorithm, 
# and prints the sorted array to the console.
#
# Global Register Map:
# $s0 = Number of elements in the array (n)
# $s1 = Total size of the array in bytes (n * 4)
# $s2 = Base address of the Main Array
# $s3 = Base address of the Auxiliary Array (used for merging)
# ==============================================================================

.text
    .globl main

    # -------------------------------------------------------------
    # MAIN FUNCTION
    # Handles user input, memory allocation, and coordinates the 
    # sorting and printing routines.
    # -------------------------------------------------------------
    main:
        # Read the number of elements (n) from the user
        li $v0, 5                # Prepare syscall for read_int
        syscall                  # Execute read_int
        move $s0, $v0            # Store n in $s0
        sll $s1, $v0, 2          # Multiply n by 4 to get array size in bytes, save in $s1
        
        # Allocate memory for the Main Array
        move $a0, $s1            # Move byte size to $a0 for sbrk
        li $v0, 9                # Prepare syscall for sbrk (dynamic allocation)
        syscall                  # Allocate memory
        move $s2, $v0            # Store the base address of the main array in $s2
        
        # Allocate memory for the Auxiliary Array (used during merge phase)
        li $v0, 9                # Prepare syscall for sbrk again
        syscall                  # Allocate memory
        move $s3, $v0            # Store the base address of the auxiliary array in $s3
        
        # Setup pointers to populate the array
        move $t0, $s2            # $t0 = Pointer to current element (starts at base)
        add $t1, $s2, $s1        # $t1 = Pointer to the end of the array (base + size)
        
    # -------------------------------------------------------------
    # ARRAY POPULATION
    # Reads 'n' integers from the user to fill the main array.
    # -------------------------------------------------------------
    buildArray:
        bge $t0, $t1, endBuildArray   # If current pointer reaches the end, stop reading
        
        li $v0, 5                     # Prepare syscall for read_int
        syscall                       # Execute read_int
        sw $v0, 0($t0)                # Store the user's integer in the current array position
        
        addi $t0, $t0, 4              # Advance pointer to the next element (4 bytes)
        j buildArray                  # Loop to read the next integer
        
    endBuildArray:
        # Prepare arguments for the mergesort function
        move $a0, $s2            # $a0 = Start address of the array
        add $a1, $s2, $s1        # $a1 = End address of the array
        
        jal mergesort            # Call the mergesort routine
        
        # Setup pointers to print the sorted array
        move $t0, $s2            # $t0 = Pointer to current element (starts at base)
        add $t1, $s2, $s1        # $t1 = Pointer to the end of the array

    # -------------------------------------------------------------
    # ARRAY PRINTING
    # Iterates through the sorted main array and prints each element.
    # -------------------------------------------------------------
    printArray:
        bge $t0, $t1, exit       # If current pointer reaches the end, finish printing
        
        lw $a0, 0($t0)           # Load the current element into $a0
        li $v0, 1                # Prepare syscall for print_int
        syscall                  # Print the integer
        
        li $a0, 32               # Load ASCII code for Space (" ") into $a0
        li $v0, 11               # Prepare syscall for print_char
        syscall                  # Print the space separator
        
        addi $t0, $t0, 4         # Advance pointer to the next element
        j printArray             # Loop to print the next integer
        
    exit:
        li $v0, 10               # Prepare syscall for exit
        syscall                  # Terminate the program execution
        
    # ==============================================================================
    # MERGESORT ALGORITHM
    # Recursive function to divide the array and sort it.
    #
    # Arguments:
    # $a0 = Start address of the current array segment
    # $a1 = End address of the current array segment
    # ==============================================================================
    mergesort:
        # Base Case Check
        sub $t0, $a1, $a0            # Calculate the byte size of the current segment
        ble $t0, 4, returnMergesort  # If segment has 1 element or is empty (<= 4 bytes), it's already sorted
    
        # Find the Midpoint to split the array
        srl $t0, $t0, 2              # Convert byte size to number of elements (size / 4)
        srl $t0, $t0, 1              # Find the middle index (elements / 2)
        sll $t1, $t0, 2              # Convert middle index back to byte offset (index * 4)
        
        add $t2, $a0, $t1            # $t2 = Address of the middle element (Start + offset)
        
        j divide                     # Proceed to the recursive divide phase
        
    # -------------------------------------------------------------
    # DIVIDE PHASE (RECURSION)
    # Pushes context to the stack, recursively sorts the left and 
    # right halves, and then merges them.
    # -------------------------------------------------------------
    divide:
        # Save context to the stack (4 items = 16 bytes)
        subi $sp, $sp, 16  # Allocate stack space
        sw $t2, 0($sp)     # Save middle array pointer
        sw $a0, 4($sp)     # Save start of array pointer
        sw $a1, 8($sp)     # Save end of array pointer
        sw $ra, 12($sp)    # Save return address for the recursive call
        
        # Sort Left Half: [Start, Middle)
        move $a1, $t2      # Set end argument to the middle pointer
        jal mergesort      # Recursive call for the left half
        
        # Restore context for the Right Half
        lw $a0, 0($sp)     # Load middle array pointer into $a0 (New Start)
        lw $a1, 8($sp)     # Load end of array pointer into $a1 (New End)
        
        # Sort Right Half: [Middle, End)
        jal mergesort      # Recursive call for the right half
        
        # Restore context for the Conquer (Merge) phase
        lw $a0, 4($sp)     # Load original start pointer into $a0
        lw $a1, 0($sp)     # Load middle pointer into $a1
        lw $a2, 8($sp)     # Load original end pointer into $a2
        
        jal conquer        # Call conquer routine to merge the two sorted halves
        
        # Restore return address and clean up stack
        lw $ra, 12($sp)    # Load original return address
        addi $sp, $sp, 16  # Deallocate stack space
        
    returnMergesort:
        jr $ra             # Return to caller
        
    # -------------------------------------------------------------
    # CONQUER (MERGE) PHASE
    # Merges two sorted sub-arrays into a single sorted sequence 
    # using the auxiliary array.
    #
    # Arguments:
    # $a0 = Start address of the Left sub-array
    # $a1 = End of Left / Start of Right sub-array (Middle)
    # $a2 = End address of the Right sub-array
    #
    # Local Register Map:
    # $t0 = Current pointer for the Left sub-array
    # $t1 = Current pointer for the Right sub-array
    # $t2 = Current pointer for the Auxiliary array ($s3)
    # $t3 = Value at Left pointer
    # $t4 = Value at Right pointer
    # -------------------------------------------------------------
    conquer:
        move $t0, $a0              # Initialize Left pointer to start of left sub-array
        move $t1, $a1              # Initialize Right pointer to start of right sub-array
        move $t2, $s3              # Initialize Aux pointer to start of auxiliary array
    
    # Main merge loop: compares elements from both sub-arrays
    while:
        bge $t0, $a1, whileRight   # If Left sub-array is exhausted, copy remaining Right elements
        bge $t1, $a2, whileLeft    # If Right sub-array is exhausted, copy remaining Left elements
        
        lw $t3, 0($t0)             # Fetch current element from Left sub-array
        lw $t4, 0($t1)             # Fetch current element from Right sub-array
        bge $t3, $t4, else         # If Left element >= Right element, branch to copy Right
        
        # (If Left element < Right element)
        sw $t3, 0($t2)             # Copy Left element to auxiliary array
        addi $t0, $t0, 4           # Advance Left pointer to next element
        addi $t2, $t2, 4           # Advance Aux pointer to next position
        j while                    # Repeat comparison
        
    else:
        # (If Right element <= Left element)
        sw $t4, 0($t2)             # Copy Right element to auxiliary array
        addi $t1, $t1, 4           # Advance Right pointer to next element
        addi $t2, $t2, 4           # Advance Aux pointer to next position
        j while                    # Repeat comparison
        
    # -------------------------------------------------------------
    # Exhaustion Handlers: Copy remaining elements when one side empties
    # -------------------------------------------------------------
    whileRight:
        bge $t1, $a2, end          # If Right sub-array is also exhausted, merge is complete
        lw $t4, 0($t1)             # Fetch remaining element from Right
        sw $t4, 0($t2)             # Copy to auxiliary array
        addi $t1, $t1, 4           # Advance Right pointer
        addi $t2, $t2, 4           # Advance Aux pointer
        j whileRight               # Loop until Right is empty
        
    whileLeft:
        bge $t0, $a1, end          # If Left sub-array is also exhausted, merge is complete
        lw $t3, 0($t0)             # Fetch remaining element from Left
        sw $t3, 0($t2)             # Copy to auxiliary array
        addi $t0, $t0, 4           # Advance Left pointer
        addi $t2, $t2, 4           # Advance Aux pointer
        j whileLeft                # Loop until Left is empty
    
    # -------------------------------------------------------------
    # Copy Back Phase: Transfer merged elements back to Main array
    # -------------------------------------------------------------
    end: 
        move $t0, $a0              # Reset pointer to start of the target segment in Main array
        move $t2, $s3              # Reset pointer to start of the Auxiliary array
    
    copyLoop:
        bge $t0, $a2, return       # If we reached the end of the segment, copy is complete
        lw $t1, 0($t2)             # Read sorted element from Auxiliary array
        sw $t1, 0($t0)             # Write element back to Main array
        addi $t0, $t0, 4           # Advance Main array pointer
        addi $t2, $t2, 4           # Advance Auxiliary array pointer
        j copyLoop                 # Loop until entire segment is copied
        
    return:
        jr $ra                     # Return to caller