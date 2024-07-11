//
//  StartScreenController.swift
//  Health
//
//  Created by Yiyang Wang on 4/8/24.
//

import Foundation
import UIKit


class StartScreenController: UIViewController {
    let number = UITextField()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        title = "Puff Packet User Study"
        view.backgroundColor = .white

        let containerView = UIView()
        view.addSubview(containerView)
        containerView.translatesAutoresizingMaskIntoConstraints = false

        number.text = "418" // change for each participant
        number.placeholder = "User ID"
        number.textAlignment = .center
        number.keyboardType = .numberPad
        number.borderStyle = .roundedRect
        containerView.addSubview(number)
        number.translatesAutoresizingMaskIntoConstraints = false
        
        let next_btn = UIButton(type: .custom)
        setupButton(next_btn, title: "Continue", action: #selector(configNextEvent))
        containerView.addSubview(next_btn)
        next_btn.translatesAutoresizingMaskIntoConstraints = false
        
        // Constraints for Container View
        NSLayoutConstraint.activate([
            containerView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            containerView.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.8),
            containerView.heightAnchor.constraint(equalToConstant: 200), // Adjust this as needed
        ])

        
        // Constraints for Number Text Field
        NSLayoutConstraint.activate([
            number.topAnchor.constraint(equalTo: containerView.topAnchor),
            number.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            number.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            number.heightAnchor.constraint(equalToConstant: 44),
        ])

        NSLayoutConstraint.activate([
            next_btn.topAnchor.constraint(equalTo: number.bottomAnchor, constant: 20),
            next_btn.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            next_btn.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            next_btn.heightAnchor.constraint(equalToConstant: 44),
        ])
        
        func setupButton(_ button: UIButton, title: String, action: Selector) {
            button.setTitle(title, for: .normal)
            button.titleLabel?.numberOfLines = 0
            button.titleLabel?.font = UIFont.systemFont(ofSize: 12, weight: .medium)
            button.backgroundColor = .systemBlue
            button.setTitleColor(.white, for: .normal)
            button.layer.cornerRadius = 8.0
            button.addTarget(self, action: action, for: .touchUpInside)
        }
    }
    
    @objc func configNextEvent() {
        view.endEditing(true)
        if number.text?.count == 0 {
            return
        }

        let target = HomeViewController()
        target.number = number.text!
        navigationController?.pushViewController(target, animated: true)
    }
}
